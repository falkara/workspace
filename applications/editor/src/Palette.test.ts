import { describe, expect, it } from '@effect/vitest';
import { Array, Option, Result, Schema, Struct } from 'effect';

import * as Design from '#src/Design';
import * as Palette from '#src/Palette';

import simulationText from '../../../libraries/simulation/Simulation.library.json?raw';

describe('declarations', () => {
  it('is a list of declarations as their schema describes them, each named once, each needing only declarations the palette offers, never itself', () => {
    const names = Palette.declarations.map((declaration) => declaration.declaration);

    expect(Palette.declarations.every(Schema.is(Palette.Declaration))).toBe(true);
    expect(new Set(names).size).toBe(names.length);
    Palette.declarations.forEach((declaration) => {
      expect(declaration.references.every((reference) => names.includes(reference))).toBe(true);
      expect(declaration.references).not.toContain(declaration.declaration);
    });
  });

  it('offers the declarations a kind of system needs first, and a function of the kind needs the kind alone', () => {
    const referencesOf = (name: string) =>
      Option.getOrThrow(Palette.findDeclaration(name)).references;

    expect(referencesOf('Falkara.Simulation.MealyMachine')).toContain(
      'CategoryTheory.Endofunctor.Coalgebra',
    );
    expect(referencesOf('Falkara.Simulation.MealyMachine.behavior')).toStrictEqual([
      'Falkara.Simulation.MealyMachine',
    ]);
  });

  it('offers what the catalog of the theory holds, whether Falkara Simulation exports it and a package can hold it or not', () => {
    const functor = Option.getOrThrow(Palette.findDeclaration('CategoryTheory.Functor'));
    const polynomial = Option.getOrThrow(Palette.findDeclaration('PFunctor'));

    expect(Palette.offeredDeclarations).toContain(functor);
    expect(functor.translated).toBe(true);
    expect(Palette.offeredDeclarations).toContain(polynomial);
    expect(polynomial.module).toBe(undefined);
    expect(polynomial.translated).toBe(false);
    // A package can hold every declaration that Falkara Simulation exports, as its package holds it.
    expect(
      Palette.declarations.filter(({ module, translated }) => module !== undefined && !translated),
    ).toStrictEqual([]);
  });

  it('gives every declaration that the design of Falkara Simulation exports, from the same module', () => {
    const simulation = Schema.decodeSync(Design.DesignJson)(simulationText);
    // Each declaration with its module, in the order of its name, as the design orders its modules by its own hand; the position of a box is the design's alone, and the palette states every export in full.
    const byName = (
      declarations: ReadonlyArray<{ readonly module: string; readonly design: Design.Declaration }>,
    ) =>
      declarations
        .map(({ module, design }) => ({
          module,
          design: Struct.omit(design, [
            'position',
            'name',
            'documentation',
            'clauses',
            'derived',
            'targets',
          ]),
        }))
        .sort((one, other) => one.design.declaration.localeCompare(other.design.declaration));
    // A member of an item of the catalog comes with the item, so the design names the item alone and the member lies in its module.
    // A declaration of the catalog that the design exports not has no module.
    const [boxes, members] = Array.partition(
      Palette.declarations.flatMap(({ module, owner, design }) =>
        module === undefined ? [] : [{ module, owner, design }],
      ),
      ({ module, owner, design }) =>
        owner === undefined ? Result.succeed({ module, design }) : Result.fail({ module, owner }),
    );
    expect(members.length).toBeGreaterThan(0);
    members.forEach(({ module, owner }) => {
      expect(Option.getOrThrow(Palette.findDeclaration(owner)).module).toBe(module);
    });
    expect(byName(boxes)).toStrictEqual(
      byName(
        (simulation.package?.modules ?? []).flatMap((module) =>
          (module.declarations ?? []).map((design) => ({ module: module.path, design })),
        ),
      ),
    );
  });

  it('finds a declaration by its title alone, in any case', () => {
    const coalgebra = Option.getOrThrow(
      Palette.findDeclaration('CategoryTheory.Endofunctor.Coalgebra'),
    );
    const behavior = Option.getOrThrow(
      Palette.findDeclaration('Falkara.Simulation.MealyMachine.behavior'),
    );

    expect(Palette.declarationMatches(coalgebra, ' coalgebra ')).toBe(true);
    // The path of its module, `Coalgebra/MealyMachine`, is no title.
    expect(Palette.declarationMatches(behavior, 'Coalgebra')).toBe(false);
  });
});

describe('primitives', () => {
  it('names every primitive once, as a box names its primitive by name', () => {
    const names = Palette.primitives.map((primitive) => primitive.name);

    expect(new Set(names).size).toBe(names.length);
  });

  it('names every port of a side once, as a wire names its ports by name', () => {
    Palette.primitives.forEach((primitive) => {
      expect(new Set(primitive.inputs.map((port) => port.name)).size).toBe(primitive.inputs.length);
      expect(new Set(primitive.outputs.map((port) => port.name)).size).toBe(
        primitive.outputs.length,
      );
    });
  });

  it('is a list of primitives as their schema describes them', () => {
    expect(Palette.primitives.every(Schema.is(Palette.Primitive))).toBe(true);
  });

  it('states every type of a port or a parameter in the type parameters of its primitive', () => {
    // The names of the type variables of a type, a name once for every place it holds.
    const variables = (type: Palette.Type): ReadonlyArray<string> =>
      type._tag === 'Variable'
        ? [type.name]
        : type._tag === 'Product'
          ? [...variables(type.first), ...variables(type.second)]
          : type._tag === 'Record'
            ? type.fields.flatMap((field) => variables(field.type))
            : type._tag === 'Stream' || type._tag === 'Sequence'
              ? variables(type.element)
              : type._tag === 'Declared'
                ? type.arguments.flatMap(variables)
                : type._tag === 'Function'
                  ? [...type.parameters.flatMap(variables), ...variables(type.result)]
                  : [];

    Palette.primitives.forEach((primitive) => {
      expect(new Set(primitive.typeParameters).size).toBe(primitive.typeParameters.length);
      expect(
        [...primitive.inputs, ...primitive.outputs, ...primitive.parameters]
          .flatMap((port) => variables(port.type))
          .filter((name) => !primitive.typeParameters.includes(name)),
      ).toStrictEqual([]);
    });
  });
});

describe('find', () => {
  it('finds a primitive the palette offers by its name', () => {
    expect(
      Option.map(Palette.find('MealyMachine.series'), (primitive) =>
        primitive.inputs.map((port) => port.name),
      ),
    ).toStrictEqual(Option.some(['first', 'second']));
  });

  it('finds nothing for a name the palette does not offer', () => {
    expect(Palette.find('MealyMachine.unknown')).toStrictEqual(Option.none());
  });

  it('finds a box of the plumbing by its name, the interface and the product of the core in groups of their own', () => {
    for (const name of ['Wiring.input', 'Wiring.output'])
      expect(
        Option.map(Palette.find(name), (primitive) => Palette.categoryOf(primitive)),
      ).toStrictEqual(Option.some('interface'));
    expect(
      Option.map(Palette.find('Wiring.pair'), (primitive) => Palette.categoryOf(primitive)),
    ).toStrictEqual(Option.some('product'));
    expect(
      Option.map(Palette.find('Wiring.delay'), (primitive) => Palette.categoryOf(primitive)),
    ).toStrictEqual(Option.some('signals'));
  });
});

describe('plumbing', () => {
  it('is a list of primitives as their schema describes them, none named as a primitive of the palette', () => {
    const names = [...Palette.primitives, ...Palette.plumbing].map((primitive) => primitive.name);

    expect(Palette.plumbing.every(Schema.is(Palette.Primitive))).toBe(true);
    expect(new Set(names).size).toBe(names.length);
  });
});

describe('offered', () => {
  it('offers the items of the catalog alone, and finds every other primitive a design may hold', () => {
    expect(Palette.offered.map((primitive) => primitive.name)).toStrictEqual([
      'Wiring.input',
      'Wiring.output',
      'Operation.abs',
      'Operation.add',
      'Operation.divide',
      'Operation.logarithm',
      'Operation.modulo',
      'Operation.multiply',
      'Operation.power',
      'Operation.root',
      'Operation.subtract',
      'Operation.homothety',
      'Operation.lineMap',
      'Operation.midpoint',
      'Operation.pointReflection',
      'Operation.compare',
      'Operation.maximum',
      'Operation.minimum',
      'Operation.equalTo',
      'Operation.greaterThan',
      'Operation.greaterThanOrEqualTo',
      'Operation.lessThan',
      'Operation.lessThanOrEqualTo',
      'Operation.notEqualTo',
      'Operation.and',
      'Operation.difference',
      'Operation.equivalent',
      'Operation.exclusiveOr',
      'Operation.implies',
      'Operation.not',
      'Operation.or',
      'Operation.cases',
      'Operation.if',
    ]);
    for (const { declaration, name } of [
      ...Palette.primitives,
      ...Palette.plumbing,
      ...Palette.derived.map((form) => form.primitive),
    ]) {
      expect(Palette.offered.some((primitive) => primitive.name === name)).toBe(
        declaration.startsWith('Catalog.'),
      );
      expect(Option.isSome(Palette.find(name))).toBe(true);
    }
    expect(
      Option.map(Palette.find('Operation.add'), (primitive) => Palette.categoryOf(primitive)),
    ).toStrictEqual(Option.some('field'));
    expect(
      Option.map(Palette.find('Operation.midpoint'), (primitive) => Palette.categoryOf(primitive)),
    ).toStrictEqual(Option.some('affine'));
    expect(
      Option.map(Palette.find('Operation.equalTo'), (primitive) => Palette.categoryOf(primitive)),
    ).toStrictEqual(Option.some('relation'));
    expect(
      Option.map(Palette.find('Operation.exclusiveOr'), (primitive) =>
        Palette.categoryOf(primitive),
      ),
    ).toStrictEqual(Option.some('booleanAlgebra'));
    expect(
      Option.map(Palette.find('Operation.if'), (primitive) => Palette.categoryOf(primitive)),
    ).toStrictEqual(Option.some('conditional'));
  });
});

describe('ofBox', () => {
  it('places a box of a machine as a box of signals in a diagram of signals, with the state of its machine where it holds more than nothing', () => {
    const ports = (
      expert: boolean,
      boxes: ReadonlyArray<{ readonly primitive: string }>,
      name: string,
    ) =>
      Option.map(Palette.ofBox(expert, boxes, name), (primitive) => ({
        inputs: primitive.inputs.map((port) => port.name),
        outputs: primitive.outputs.map((port) => port.name),
        parameters: primitive.parameters.map((port) => port.name),
      }));
    const signals = [{ primitive: 'Wiring.input' }];

    expect(ports(true, [], 'MealyMachine.ofFunction')).toStrictEqual(
      Option.some({ inputs: [], outputs: ['machine'], parameters: ['f'] }),
    );
    expect(ports(true, signals, 'MealyMachine.ofFunction')).toStrictEqual(
      Option.some({ inputs: ['input'], outputs: ['output'], parameters: ['f'] }),
    );
    expect(ports(true, signals, 'MealyMachine.make')).toStrictEqual(
      Option.some({ inputs: ['input'], outputs: ['output'], parameters: ['structure', 'state'] }),
    );
    expect(ports(true, signals, 'MealyMachine.series')).toStrictEqual(
      Option.some({ inputs: ['first', 'second'], outputs: ['machine'], parameters: [] }),
    );
  });

  it('places a box of a machine as a box of signals in production before any box of the plumbing is placed, as every design is a diagram of signals there, and an operation makes a diagram of signals where the checker elaborates Lean', () => {
    expect(
      Option.map(
        Palette.ofBox(false, [{ primitive: 'MealyMachine.ofFunction' }], 'MealyMachine.ofFunction'),
        (primitive) => ({
          inputs: primitive.inputs.map((port) => port.name),
          outputs: primitive.outputs.map((port) => port.name),
        }),
      ),
    ).toStrictEqual(Option.some({ inputs: ['input'], outputs: ['output'] }));
    expect(Palette.isSignals(false, [])).toBe(true);
    expect(Palette.isSignals(true, [])).toBe(false);
    expect(Palette.isSignals(true, [{ primitive: 'Operation.add' }])).toBe(true);
  });
});

describe('delay', () => {
  it('marks the delay apart from every other primitive and box of the plumbing', () => {
    expect(
      [...Palette.primitives, ...Palette.plumbing]
        .filter((primitive) => primitive.delay)
        .map((primitive) => primitive.title),
    ).toStrictEqual(['Delay']);
  });
});
