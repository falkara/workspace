import { Equivalence, Option, Schema, Struct } from 'effect';

import * as Theory from '#src/Design.theory';
import type * as Palette from '#src/Palette';
import type * as Value from '#src/Value';
import * as ValueTheory from '#src/Value.theory';

/**
 * A schema of a place on the canvas, from its origin, in CSS pixels.
 *
 * The theory states the design file once, in `theory/Design/Format/Schema.lean`, and the program `elaborator` writes its schemas into `Design.theory.ts`, `lake exe elaborator schemas ../applications/editor/src` from `theory`, so that the editor reads and writes the file Lean reads and no other.
 */
export { Position } from '#src/Design.theory';

/** A schema of a port of a box, as the theory states it: the box by its id, and the port by the name the primitive of the box gives it. */
export { Port } from '#src/Design.theory';

/** A schema of a box, as the theory states it: a primitive of the theory placed on the canvas, with the name the person gave it and its position, which Lean reads and keeps none of. */
export { Box } from '#src/Design.theory';

/** A schema of a wire, as the theory states it: the composition of two boxes, from an output port of one to an input port of the other. */
export { Wire } from '#src/Design.theory';

/** A schema of the package of npm that the program of a design ships as, its name and how it ships, one of `packageKinds`, as the theory states it, which Lean reads and keeps none of. */
export { Package, packageKinds } from '#src/Design.theory';

/** A schema of a destination of the package of a design, placed on the canvas, as the theory states it: a registry, one of `registryKinds` in one of `registryTargets`, or files in one of `packageTargets`. Lean reads its position and keeps none. */
export { Destination, packageTargets, registryKinds, registryTargets } from '#src/Design.theory';

/** A schema of a declaration of the theory that a module of a library exports, placed in the module as a box, with the names and the comments its package takes, as the theory states it. */
export { Declaration } from '#src/Design.theory';

/** A schema of a module of the package of a library, as the theory states it: its path, the module of the theory the translator writes it from, and the declarations it exports. */
export { Module } from '#src/Design.theory';

/** A schema of the place of a destination of a package, which no two destinations of one package share: a registry, one of `registryKinds`, or files. */
export const Place = Schema.Literals([...Theory.registryKinds, 'files']);

/** The place of a destination of a package. */
export type Place = typeof Place.Type;

/** A schema of a target that a package is written in, one of `packageTargets`. */
export const PackageTarget = Schema.Literals(Theory.packageTargets);

/** A target that a package is written in. */
export type PackageTarget = typeof PackageTarget.Type;

/**
 * Gives the place of a destination, its registry or files.
 *
 * @param destination The destination.
 */
export const placeOf = (destination: Theory.Destination): Place =>
  destination._tag === 'Registry' ? destination.registry : 'files';

/**
 * Gives the targets that a place takes, as the theory states them.
 *
 * @param place The place.
 */
export const targetsOf = (place: Place): ReadonlyArray<PackageTarget> =>
  place === 'files' ? Theory.packageTargets : Theory.registryTargets;

/**
 * Gives the destination at a place in a target, or none where the place takes no such target.
 *
 * @param place The place.
 * @param target The target that the package is written in there.
 * @param position Where the top left corner of the node of the destination lies on the canvas.
 */
export const destinationOf = (
  place: Place,
  target: PackageTarget,
  position: Theory.Position,
): Option.Option<Theory.Destination> => {
  if (place === 'files') return Option.some({ _tag: 'Files', target, position });
  return Option.map(
    Option.fromNullishOr(Theory.registryTargets.find((taken) => taken === target)),
    (taken) => ({ _tag: 'Registry', registry: place, target: taken, position }),
  );
};

/** The longest name that npm takes for a package, its scope included. */
const packageNameLength = 214;

/**
 * Tells whether a text is a name that npm takes for a new package: at most 214 characters, in
 * lowercase, of letters, digits, `-`, `.`, `_` and `~`, not opening with `.` or `_`, under a scope
 * `@scope/` where it has one.
 *
 * @param name The text to tell of.
 */
const isPackageName = (name: string): boolean =>
  name.length <= packageNameLength &&
  /^(?:@[a-z0-9-~][a-z0-9-._~]*\/)?[a-z0-9-~][a-z0-9-._~]*$/.test(name);

/**
 * Gives the name of a package that a design file suggests, its name without its extensions in
 * lowercase, every run of what npm takes in no name a `-`, or `design` where nothing of it is left.
 *
 * @param file The name of the design file, or none for a design never opened or saved.
 */
export const packageNameOf = (file: string | null): string => {
  const suggested = (file ?? '')
    .replace(/\..*$/, '')
    .toLowerCase()
    .replace(/[^a-z0-9-._~]+/g, '-')
    .replace(/^[-._]+|[-.]+$/g, '');
  return isPackageName(suggested) && suggested !== '' ? suggested : 'design';
};

/** A schema of the design file: the boxes of an application and the wires between them, as the theory states it, which Lean is to elaborate later, with its type. No two boxes share an id, every wire joins boxes of the design, and no input port takes more than one wire, the invariants of a design that `theory/Design/Format/Read.lean` states once and refuses a file by, and the program `elaborator` writes as the checks of the schema with the same messages, so that a design read from a file is one the editor could have made. */
export { Design } from '#src/Design.theory';

/** A schema of the design file as the JSON text it is kept in, written indented by two spaces, a value to a line, so that a person reads it and a change to it shows line by line. */
export const DesignJson = Schema.fromJsonString(Theory.Design, { space: 2 });

/** The design a JSON text holds; or a failure with the reason when the text is not JSON or not a design. */
export const fromJson = Schema.decodeExit(DesignJson);

/** The JSON text of a design; or a failure with the reason when the design breaks what the schema checks. */
export const toJson = Schema.encodeExit(DesignJson);

/** Tells whether two designs give Lean the same terms to elaborate: the same boxes by id, primitive, parameters and values, in their order, and the same wires, wherever the boxes lie and whatever the person named them, as Lean reads no position and no name. */
export const isSameElaboration: Equivalence.Equivalence<Theory.Design> = Equivalence.mapInput(
  Schema.toEquivalence(
    Schema.Struct({
      boxes: Schema.Array(Theory.Box.mapFields(Struct.omit(['position', 'name']))),
      wires: Schema.Array(Theory.Wire),
    }),
  ),
  (design: Theory.Design) => ({
    boxes: design.boxes.map(Struct.omit(['position', 'name'])),
    wires: design.wires,
  }),
);

/** The design with nothing on the canvas, which every new design starts as. */
export const empty: Theory.Design = { boxes: [], wires: [] };

/** Whether a design holds nothing: no box, and no package, which a library holds without a box. */
export const isEmpty = (design: Theory.Design): boolean =>
  design.boxes.length === 0 && design.package === undefined;

/** The design with a box placed on the canvas after the others. The id of the box is one no box of the design has. */
export const add =
  (box: Theory.Box) =>
  (design: Theory.Design): Theory.Design => ({
    ...design,
    boxes: [...design.boxes, box],
  });

/** The design with the box of an id moved to a position. */
export const move =
  (id: string, position: Theory.Position) =>
  (design: Theory.Design): Theory.Design => ({
    ...design,
    boxes: design.boxes.map((box) => (box.id === id ? { ...box, position } : box)),
  });

/** The design without the box of an id and without every wire that left or entered it, as a wire joins two boxes of the design. */
export const remove =
  (id: string) =>
  (design: Theory.Design): Theory.Design => ({
    ...design,
    boxes: design.boxes.filter((box) => box.id !== id),
    wires: design.wires.filter((wire) => wire.from.box !== id && wire.to.box !== id),
  });

/** The design with a wire drawn, in place of any wire that entered the same input port, as an input takes one value. */
export const connect =
  (wire: Theory.Wire) =>
  (design: Theory.Design): Theory.Design => ({
    ...design,
    wires: [
      ...design.wires.filter(
        (drawn) => drawn.to.box !== wire.to.box || drawn.to.port !== wire.to.port,
      ),
      wire,
    ],
  });

/** The design without the wire that enters an input port, which names the wire, as no input port takes two. */
export const disconnect =
  (to: Theory.Port) =>
  (design: Theory.Design): Theory.Design => ({
    ...design,
    wires: design.wires.filter((wire) => wire.to.box !== to.box || wire.to.port !== to.port),
  });

/** The design with the box of an id named, or with its name taken away where the name is empty, so that it goes by the title of its primitive and its number again. */
export const rename =
  (id: string, name: string) =>
  (design: Theory.Design): Theory.Design => ({
    ...design,
    boxes: design.boxes.map((box) =>
      box.id !== id
        ? box
        : name.trim() === ''
          ? Struct.omit(box, ['name'])
          : { ...box, name: name.trim() },
    ),
  });

/** The design with a parameter of the box of an id written anew. */
export const setParameter =
  (id: string, name: string, value: string) =>
  (design: Theory.Design): Theory.Design => ({
    ...design,
    boxes: design.boxes.map((box) =>
      box.id === id ? { ...box, parameters: { ...box.parameters, [name]: value } } : box,
    ),
  });

/** The design with the value of a parameter of the box of an id given anew. */
export const setValue =
  (id: string, name: string, value: Value.Value) =>
  (design: Theory.Design): Theory.Design => ({
    ...design,
    boxes: design.boxes.map((box) =>
      box.id === id ? { ...box, values: { ...box.values, [name]: value } } : box,
    ),
  });

// The values of a box of the diagram of a derived form, as the program `palette` encodes them; a value the editor cannot read is left out, which a check then refuses as a parameter without a value.
const decodedValuesOf = (
  values: Readonly<Record<string, ValueTheory.ValueEncoded>>,
): Record<string, Value.Value> =>
  Object.fromEntries(
    Object.entries(values).flatMap(([name, value]): ReadonlyArray<[string, Value.Value]> =>
      Option.match(Schema.decodeOption(ValueTheory.Value)(value), {
        onNone: () => [],
        onSome: (decoded) => [[name, decoded]],
      }),
    ),
  );

/**
 * The design with one level of derived boxes unfolded, as `theory/Design/Wiring/Derived.lean` unfolds it before the checker compiles a design: every box of the diagram of a derived box takes the id of the derived box, a hyphen and its id in the diagram, with `-derived1`, `-derived2` and so on after the id of the derived box where a box has one of these ids already, every source of an input port of the derived box is wired to the boxes that its input feeds in the diagram, and every box that an output port feeds to the source of that output in the diagram, a source that is itself an output of a derived box followed to the box that gives the value.
 *
 * @param forms The derived forms, as the palette offers them.
 * @param only The id of the one derived box to unfold, or none to unfold every one.
 * @param place Where a box of the diagram of a derived box lies, by the derived box and the place of the box among those of the diagram.
 * @param reserved The ids that no box of the diagram of a derived box takes beside those of the design.
 */
export const unfoldOnce =
  (
    forms: ReadonlyArray<Palette.Derived>,
    only?: string,
    place: (box: Theory.Box, index: number) => Theory.Position = (box) => box.position,
    reserved: ReadonlyArray<string> = [],
  ) =>
  (design: Theory.Design): Theory.Design => {
    // Every derived box with its form, the boxes that take its place, and its stem, the text before the hyphen in their ids: the id of the derived box, or the first of the id with `-derived1`, `-derived2` and so on that gives ids that no box has, itself no id of a box, as `ownerOf` finds the derived box by it.
    const { derived } = design.boxes.reduce<{
      readonly derived: ReadonlyArray<{
        readonly box: Theory.Box;
        readonly form: Palette.Derived;
        readonly inner: Palette.Derived['boxes'];
        readonly stem: string;
      }>;
      readonly taken: ReadonlyArray<string>;
    }>(
      (current, box) => {
        const form = forms.find((form) => form.primitive.name === box.primitive);
        if (form === undefined || (only !== undefined && box.id !== only)) return current;
        const inner = form.boxes.filter(
          (inner) => inner.primitive !== 'Wiring.input' && inner.primitive !== 'Wiring.output',
        );
        const others = current.taken.filter((id) => id !== box.id);
        const idsOf = (stem: string): ReadonlyArray<string> => [
          stem,
          ...inner.map(({ id }) => `${stem}-${id}`),
        ];
        // One stem more than the other ids, each of which rules out one at most.
        const stem =
          [box.id, ...current.taken.map((_, index) => `${box.id}-derived${index + 1}`)].find(
            (stem) => idsOf(stem).every((id) => !others.includes(id)),
          ) ?? box.id;
        return {
          derived: [...current.derived, { box, form, inner, stem }],
          taken: [...current.taken, ...idsOf(stem)],
        };
      },
      { derived: [], taken: [...reserved, ...design.boxes.map(({ id }) => id)] },
    );
    if (derived.length === 0) return design;
    const isOf = (form: Palette.Derived, id: string, primitive: string): boolean =>
      form.boxes.some((box) => box.id === id && box.primitive === primitive);
    const rebase = (stem: string, port: Theory.Port): Theory.Port => ({
      box: `${stem}-${port.box}`,
      port: port.port,
    });
    const sourceOf = (port: Theory.Port): Theory.Port | undefined =>
      design.wires.find((wire) => wire.to.box === port.box && wire.to.port === port.port)?.from;
    const innerSourceOf = (
      box: Theory.Box,
      form: Palette.Derived,
      stem: string,
      port: Theory.Port,
    ): Theory.Port | undefined =>
      isOf(form, port.box, 'Wiring.input')
        ? sourceOf({ box: box.id, port: port.box })
        : rebase(stem, port);
    // Follows a source through the derived boxes that give it, a step for every box at most.
    const resolve = (source: Theory.Port | undefined): Theory.Port | undefined =>
      design.boxes.reduce<Theory.Port | undefined>((current) => {
        const found =
          current === undefined ? undefined : derived.find(({ box }) => box.id === current.box);
        if (current === undefined || found === undefined) return current;
        const wire = found.form.wires.find(
          (wire) => wire.to.box === current.port && wire.to.port === 'signal',
        );
        return wire === undefined
          ? undefined
          : innerSourceOf(found.box, found.form, found.stem, wire.from);
      }, source);
    const isDerived = (id: string): boolean => derived.some(({ box }) => box.id === id);
    return {
      ...design,
      boxes: design.boxes.flatMap((box) => {
        const found = derived.find((found) => found.box.id === box.id);
        return found === undefined
          ? [box]
          : found.inner.map((inner, index) => ({
              id: `${found.stem}-${inner.id}`,
              primitive: inner.primitive,
              position: place(box, index),
              parameters: {},
              ...(Object.keys(inner.values).length === 0
                ? {}
                : { values: decodedValuesOf(inner.values) }),
            }));
      }),
      wires: [
        ...design.wires
          .filter((wire) => !isDerived(wire.to.box))
          .flatMap((wire) => {
            const from = resolve(wire.from);
            return from === undefined ? [] : [{ ...wire, from }];
          }),
        ...derived.flatMap(({ box, form, stem }) =>
          form.wires
            .filter((wire) => !isOf(form, wire.to.box, 'Wiring.output'))
            .flatMap((wire) => {
              const from = resolve(innerSourceOf(box, form, stem, wire.from));
              return from === undefined ? [] : [{ from, to: rebase(stem, wire.to) }];
            }),
        ),
      ],
    };
  };

/** The design with every derived box unfolded, by an unfolding for every derived form and one more, as the checker unfolds it, so that the ids of its boxes are those the checker gives in its diagnostics. */
export const unfold =
  (forms: ReadonlyArray<Palette.Derived>) =>
  (design: Theory.Design): Theory.Design =>
    Array.from({ length: forms.length + 1 }).reduce<Theory.Design>(
      (current) =>
        unfoldOnce(
          forms,
          undefined,
          undefined,
          design.boxes.map(({ id }) => id),
        )(current),
      design,
    );

/** The id of the box of a design that a box of an unfolded design comes from: the box itself where the design holds it, else the derived box whose id and a hyphen start its id, the longest where several do, or none. */
export const ownerOf = (design: Theory.Design, id: string): string | undefined =>
  design.boxes.some((box) => box.id === id)
    ? id
    : design.boxes
        .filter((box) => id.startsWith(`${box.id}-`))
        .reduce<string | undefined>(
          (longest, box) =>
            longest === undefined || box.id.length > longest.length ? box.id : longest,
          undefined,
        );

/**
 * A package with a placeholder in every field that Lean asks of a library it publishes and the package lacks, so that a library the editor starts passes the check before its author writes them: the version `0.0.0`, from which Changesets moves it, the license `UNLICENSED`, which npm reads as no license granted, and every text empty but the readme, which carries the name as its title. A field the package holds stays, and a package that is no library is as it is.
 *
 * @param chosen The package.
 */
export const publishedOf = (chosen: Theory.Package): Theory.Package =>
  chosen.kind !== 'library'
    ? chosen
    : {
        version: '0.0.0',
        description: '',
        license: 'UNLICENSED',
        author: '',
        repository: '',
        directory: '',
        readme: `# ${chosen.name}\n`,
        licenseText: '',
        changelog: '',
        ...chosen,
      };

/**
 * A new library of a name, with placeholders in every field of publishing, `publishedOf`.
 *
 * @param name The name of the package.
 */
export const libraryOf = (name: string): Theory.Package => publishedOf({ name, kind: 'library' });

/**
 * The design with its package of npm chosen, or with none where none is given.
 *
 * @param chosen The name and the kind of the package, or none.
 */
export const setPackage =
  (chosen: Theory.Package | null) =>
  (design: Theory.Design): Theory.Design =>
    chosen === null ? Struct.omit(design, ['package']) : { ...design, package: chosen };

/**
 * The design with the node of its package placed on the canvas; a design without a package as it is.
 *
 * @param position Where the top left corner of the node lies.
 */
export const movePackage =
  (position: Theory.Position) =>
  (design: Theory.Design): Theory.Design =>
    design.package === undefined ? design : { ...design, package: { ...design.package, position } };

/**
 * The design whose library exports a declaration from a module it holds, its box where it is placed in the group of the module, or laid out in the lines of the group where it is placed nowhere; a design whose package is no library, holds no module of the path, as no module is made for a declaration, or holds the declaration already, as it is.
 *
 * @param placed The declaration as the module exports it, by its name in Lean.
 * @param path The path of the module.
 * @param position Where its box lies, from the top left corner of the group of the module, if it was dropped there.
 */
export const addDeclaration =
  (placed: Theory.Declaration, path: string, position?: Theory.Position) =>
  (design: Theory.Design): Theory.Design => {
    const chosen = design.package;
    if (chosen?.kind !== 'library') return design;
    const modules = chosen.modules ?? [];
    if (
      !modules.some((module) => module.path === path) ||
      modules.some((module) =>
        (module.declarations ?? []).some((each) => each.declaration === placed.declaration),
      )
    )
      return design;
    const declared = position === undefined ? placed : { ...placed, position };
    return {
      ...design,
      package: {
        ...chosen,
        modules: modules.map((module) =>
          module.path === path
            ? { ...module, declarations: [...(module.declarations ?? []), declared] }
            : module,
        ),
      },
    };
  };

/**
 * Gives the path of the module of the library of a design that exports a declaration, none where no module exports it.
 *
 * @param design The design.
 * @param declaration The declaration, by its name in Lean.
 */
export const moduleOfDeclaration = (
  design: Theory.Design,
  declaration: string,
): string | undefined =>
  design.package?.modules?.find((module) =>
    (module.declarations ?? []).some((each) => each.declaration === declaration),
  )?.path;

/**
 * The design whose library exports a declaration from another module, its box placed in the group of that module, after the declarations the module exports; the module it left keeps exporting the rest, none too, as a module the person made stays until they remove it; a design whose library exports no such declaration, or holds no module of the path, as it is.
 *
 * @param declaration The declaration, by its name in Lean.
 * @param path The path of the module it moves to.
 * @param position Where its box lies, from the top left corner of the group of the module.
 */
export const moveDeclarationTo =
  (declaration: string, path: string, position: Theory.Position) =>
  (design: Theory.Design): Theory.Design => {
    const modules = design.package?.modules;
    const found = modules
      ?.flatMap((module) => module.declarations ?? [])
      .find((each) => each.declaration === declaration);
    if (
      design.package === undefined ||
      modules === undefined ||
      found === undefined ||
      !modules.some((module) => module.path === path)
    )
      return design;
    return {
      ...design,
      package: {
        ...design.package,
        modules: modules.map((module) => {
          const kept = (module.declarations ?? []).filter(
            (each) => each.declaration !== declaration,
          );
          return module.path === path
            ? { ...module, declarations: [...kept, { ...found, position }] }
            : module.declarations?.some((each) => each.declaration === declaration) === true
              ? { ...module, declarations: kept }
              : module;
        }),
      },
    };
  };

/**
 * The design whose library takes a module of its own, which exports nothing yet, named `Module`, or `Module` and the first number from 2 that no module of the library is named by, after its other modules; a design with no package becomes a library of a name first, and a design that ships as an application stays as it is.
 *
 * @param position Where the top left corner of the group of the module lies in the frame of the package, from the top left corner of the frame, if the person placed it.
 * @param packageName The name on npm that a design with no package takes as a library, `packageNameOf` its file.
 */
export const addModule =
  (position: Theory.Position | undefined, packageName: string) =>
  (design: Theory.Design): Theory.Design => {
    // A design with no package becomes a library of the name, so that a module is added to any design that ships as no application.
    const chosen: Theory.Package = design.package ?? libraryOf(packageName);
    if (chosen.kind !== 'library') return design;
    const modules = chosen.modules ?? [];
    const taken = new Set(modules.map((module) => module.path));
    let count = 1;
    while (taken.has(count === 1 ? 'Module' : `Module${count}`)) count += 1;
    const path = count === 1 ? 'Module' : `Module${count}`;
    return {
      ...design,
      package: {
        ...chosen,
        modules: [
          ...modules,
          { path, declarations: [], ...(position === undefined ? {} : { position }) },
        ],
      },
    };
  };

/**
 * Tells whether a text is the path of a module of a library: names that start with a letter and hold letters and digits alone, apart by `/`, as the package exports its modules by these paths and writes each into a file of its source.
 *
 * @param text The text to tell of.
 */
export const isModulePath = (text: string): boolean =>
  /^[A-Za-z][A-Za-z0-9]*(\/[A-Za-z][A-Za-z0-9]*)*$/.test(text);

/**
 * The design whose library holds a module under another path, every declaration and the place of its group kept; a design whose library holds no module of the path, or one of the new path already, or whose new path is no path of a module, as it is.
 *
 * @param path The path of the module.
 * @param renamed The path the module takes.
 */
export const renameModule =
  (path: string, renamed: string) =>
  (design: Theory.Design): Theory.Design => {
    const modules = design.package?.modules;
    if (
      design.package === undefined ||
      modules === undefined ||
      !isModulePath(renamed) ||
      !modules.some((module) => module.path === path) ||
      modules.some((module) => module.path === renamed)
    )
      return design;
    return {
      ...design,
      package: {
        ...design.package,
        modules: modules.map((module) =>
          module.path === path ? { ...module, path: renamed } : module,
        ),
      },
    };
  };

/**
 * The design whose library holds a module no longer, nor any declaration it exports; a design whose library holds no module of the path as it is.
 *
 * @param path The path of the module.
 */
export const removeModule =
  (path: string) =>
  (design: Theory.Design): Theory.Design =>
    design.package?.modules?.some((module) => module.path === path) === true
      ? {
          ...design,
          package: {
            ...design.package,
            modules: design.package.modules.filter((module) => module.path !== path),
          },
        }
      : design;

/**
 * Tells whether the person placed or sized anything in the frame of the package of a design: the frame itself, the group of a module, or the box of a declaration.
 *
 * @param design The design to tell of.
 */
export const isArranged = (design: Theory.Design): boolean =>
  design.package?.size !== undefined ||
  (design.package?.modules ?? []).some(
    (module) =>
      module.position !== undefined ||
      module.size !== undefined ||
      (module.declarations ?? []).some((declaration) => declaration.position !== undefined),
  );

/**
 * The design with the frame of its package compacted, as a formatter leaves a text: the frame, the group of every module and the box of every declaration keep no size and no place of their own, so that each lies in the lines of what holds it, as close to the others as the layout sets them; a design in which nothing was placed or sized as it is.
 *
 * @param design The design to compact.
 */
export const compact = (design: Theory.Design): Theory.Design => {
  if (design.package === undefined || !isArranged(design)) return design;
  const { size: _frame, modules, ...shipped } = design.package;
  return {
    ...design,
    package: {
      ...shipped,
      ...(modules === undefined
        ? {}
        : {
            modules: modules.map(({ position: _place, size: _size, declarations, ...module }) => ({
              ...module,
              ...(declarations === undefined
                ? {}
                : {
                    declarations: declarations.map(({ position: _at, ...declaration }) => ({
                      ...declaration,
                    })),
                  }),
            })),
          }),
    },
  };
};

/**
 * The design with the frame of its package sized on the canvas; a design without a package as it is.
 *
 * @param size How large the frame is.
 */
export const resizePackage =
  (size: { readonly width: number; readonly height: number }) =>
  (design: Theory.Design): Theory.Design =>
    design.package === undefined ? design : { ...design, package: { ...design.package, size } };

/**
 * The design with the group of a module of its library sized in the frame of the package; a design whose package holds no such module as it is.
 *
 * @param path The path of the module.
 * @param size How large the group is.
 */
export const resizeModule =
  (path: string, size: { readonly width: number; readonly height: number }) =>
  (design: Theory.Design): Theory.Design =>
    design.package?.modules?.some((module) => module.path === path) === true
      ? {
          ...design,
          package: {
            ...design.package,
            modules: design.package.modules.map((module) =>
              module.path === path ? { ...module, size } : module,
            ),
          },
        }
      : design;

/**
 * The design with the group of a module of its library placed in the frame of the package, from the top left corner of the frame; a design whose package holds no such module as it is.
 *
 * @param path The path of the module.
 * @param position Where the top left corner of the group lies, from the top left corner of the frame.
 */
export const moveModule =
  (path: string, position: Theory.Position) =>
  (design: Theory.Design): Theory.Design =>
    design.package?.modules?.some((module) => module.path === path) === true
      ? {
          ...design,
          package: {
            ...design.package,
            modules: design.package.modules.map((module) =>
              module.path === path ? { ...module, position } : module,
            ),
          },
        }
      : design;

/**
 * The design whose library exports a declaration no longer, and no longer the module that exported it where the declaration was the last of the module, as a module exports what its boxes are; a design whose library exports no such declaration as it is.
 *
 * @param name The name of the declaration in Lean.
 */
export const removeDeclaration =
  (name: string) =>
  (design: Theory.Design): Theory.Design =>
    design.package?.modules === undefined || !isExported(design, name)
      ? design
      : {
          ...design,
          package: {
            ...design.package,
            modules: design.package.modules.flatMap((module) => {
              if (!(module.declarations ?? []).some((each) => each.declaration === name))
                return [module];
              const kept = (module.declarations ?? []).filter((each) => each.declaration !== name);
              return kept.length === 0 ? [] : [{ ...module, declarations: kept }];
            }),
          },
        };

/**
 * Tells whether the library of a design exports a declaration, by its name in Lean.
 *
 * @param design The design.
 * @param name The name of the declaration in Lean.
 */
export const isExported = (design: Theory.Design, name: string): boolean =>
  (design.package?.modules ?? []).some((module) =>
    (module.declarations ?? []).some((each) => each.declaration === name),
  );

/**
 * The design with the box of a declaration a module of its library exports placed in the group of the module, from the top left corner of the group; a design whose package holds no such declaration as it is.
 *
 * @param declaration The name of the declaration in Lean.
 * @param position Where the top left corner of the box lies, from the top left corner of the group.
 */
export const moveDeclaration =
  (declaration: string, position: Theory.Position) =>
  (design: Theory.Design): Theory.Design =>
    design.package?.modules === undefined
      ? design
      : {
          ...design,
          package: {
            ...design.package,
            modules: design.package.modules.map((module) =>
              module.declarations?.some((each) => each.declaration === declaration) === true
                ? {
                    ...module,
                    declarations: module.declarations.map((each) =>
                      each.declaration === declaration ? { ...each, position } : each,
                    ),
                  }
                : module,
            ),
          },
        };

/**
 * The design with the node of a destination of its package placed on the canvas; a design whose package goes to no such place as it is.
 *
 * @param place The place of the destination.
 * @param position Where the top left corner of the node lies.
 */
export const moveDestination =
  (place: Place, position: Theory.Position) =>
  (design: Theory.Design): Theory.Design =>
    design.package?.destinations?.some((destination) => placeOf(destination) === place) === true
      ? {
          ...design,
          package: {
            ...design.package,
            destinations: design.package.destinations.map((destination) =>
              placeOf(destination) === place ? { ...destination, position } : destination,
            ),
          },
        }
      : design;
