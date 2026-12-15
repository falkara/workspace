import { describe, expect, it } from '@effect/vitest';
import { Option, Schema, Struct } from 'effect';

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

  it('gives every declaration that the design of Falkara Simulation exports, from the same module, the design naming the declaration alone, as the binding states its name and its comments', () => {
    const simulation = Schema.decodeSync(Design.DesignJson)(simulationText);
    // Each declaration with its module, in the order of its name, as the design orders its modules by its own hand; the position of a box is the design's alone, and the name and the comments are the binding's.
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
    expect(byName(Palette.declarations)).toStrictEqual(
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

  it('finds a box of the plumbing by its name, the product of the core in a group of its own', () => {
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
  it('offers the operations, the plumbing and the boxes the checker of production takes where no checker elaborates Lean, and every primitive where one does', () => {
    expect(Palette.offered(false).map((primitive) => primitive.name)).toStrictEqual([
      ...Palette.primitives
        .filter((primitive) => primitive.leaf)
        .map((primitive) => primitive.name),
      'Operation.add',
      'Operation.subtract',
      'Operation.multiply',
      'Operation.divide',
      'Operation.power',
      'Operation.root',
      'Operation.logarithm',
      'Operation.modulo',
      'Operation.minimum',
      'Operation.maximum',
      'Operation.compare',
      'Operation.equalTo',
      'Operation.notEqualTo',
      'Operation.lessThan',
      'Operation.lessThanOrEqualTo',
      'Operation.greaterThan',
      'Operation.greaterThanOrEqualTo',
      'Operation.and',
      'Operation.or',
      'Operation.not',
      'Operation.implies',
      'Operation.exclusiveOr',
      'Operation.equivalent',
      'Operation.difference',
      'Operation.if',
      'Operation.cases',
      'Derived.accumulator',
      'Derived.nand',
      'Derived.nor',
      'Derived.multiplexer',
      'Derived.halfAdder',
      'Derived.fullAdder',
      ...Palette.plumbing.map((primitive) => primitive.name),
    ]);
    expect(Palette.offered(true)).toHaveLength(
      Palette.primitives.length +
        Palette.operations.length +
        Palette.derived.length +
        Palette.plumbing.length,
    );
    expect(
      Option.map(Palette.find('Operation.add'), (primitive) => Palette.categoryOf(primitive)),
    ).toStrictEqual(Option.some('field'));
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

describe('isOfMode', () => {
  it('offers in Circuits the plumbing, the Boolean algebra and the gates and adders built of it alone', () => {
    expect(
      Palette.offered(true)
        .filter((primitive) => Palette.isOfMode('circuits', primitive))
        .map((primitive) => primitive.name),
    ).toStrictEqual([
      'Operation.and',
      'Operation.or',
      'Operation.not',
      'Operation.implies',
      'Operation.exclusiveOr',
      'Operation.equivalent',
      'Operation.difference',
      'Derived.nand',
      'Derived.nor',
      'Derived.multiplexer',
      'Derived.halfAdder',
      'Derived.fullAdder',
      ...Palette.plumbing.map((primitive) => primitive.name),
    ]);
  });

  it('offers in Signals every primitive but the gates and adders that only a circuit takes', () => {
    expect(
      Palette.offered(true)
        .filter((primitive) => !Palette.isOfMode('signals', primitive))
        .map((primitive) => primitive.name),
    ).toStrictEqual([
      'Derived.nand',
      'Derived.nor',
      'Derived.multiplexer',
      'Derived.halfAdder',
      'Derived.fullAdder',
    ]);
  });
});
