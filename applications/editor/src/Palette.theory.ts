// Written by the palette program from `Falkara.Simulation.Coalgebra.MealyMachine`, so every change by hand is lost when the palette program runs.
import { Array, BigInt, Function, Option, type Ordering, Rational } from 'effect';

import type * as Palette from '#src/Palette';

/** The primitives of the theory that `Falkara.Simulation.Coalgebra.MealyMachine` declares, in the order of their declarations. */
export const primitives: ReadonlyArray<Palette.Primitive> = [
  {
    name: 'MealyMachine.make',
    declaration: 'Falkara.Simulation.MealyMachine',
    title: 'Mealy machine',
    description:
      'A Mealy machine, which gives from every state upon every input an output and the next state in a monad.',
    typeParameters: ['Input', 'Output', 'State'],
    inputs: [],
    outputs: [
      {
        name: 'machine',
        type: {
          _tag: 'Declared',
          name: 'MealyMachine',
          arguments: [
            { _tag: 'Variable', name: 'Input' },
            { _tag: 'Variable', name: 'Output' },
            { _tag: 'Variable', name: 'State' },
          ],
        },
      },
    ],
    parameters: [
      {
        name: 'structure',
        type: {
          _tag: 'Function',
          parameters: [{ _tag: 'Variable', name: 'State' }],
          result: {
            _tag: 'Function',
            parameters: [{ _tag: 'Variable', name: 'Input' }],
            result: {
              _tag: 'Record',
              name: 'BinaryProductFunctor',
              fields: [
                { name: 'output', type: { _tag: 'Variable', name: 'Output' } },
                { name: 'next', type: { _tag: 'Variable', name: 'State' } },
              ],
            },
          },
        },
      },
    ],
    leaf: false,
    delay: false,
    signals: {
      inputs: [{ name: 'input', type: { _tag: 'Variable', name: 'Input' } }],
      outputs: [{ name: 'output', type: { _tag: 'Variable', name: 'Output' } }],
      parameters: [
        {
          name: 'structure',
          type: {
            _tag: 'Function',
            parameters: [{ _tag: 'Variable', name: 'State' }],
            result: {
              _tag: 'Function',
              parameters: [{ _tag: 'Variable', name: 'Input' }],
              result: {
                _tag: 'Record',
                name: 'BinaryProductFunctor',
                fields: [
                  { name: 'output', type: { _tag: 'Variable', name: 'Output' } },
                  { name: 'next', type: { _tag: 'Variable', name: 'State' } },
                ],
              },
            },
          },
        },
        { name: 'state', type: { _tag: 'Variable', name: 'State' } },
      ],
    },
    source: {
      lean: `abbrev MealyMachine (Input Output : Type u) (m : Type u → Type u := Id) [Monad m]
    [LawfulMonad m] :=
  CategoryTheory.Endofunctor.Coalgebra
    ((CategoryTheory.Limits.Types.binaryProductFunctor.obj Output ⋙
      CategoryTheory.ofTypeFunctor m) ⋙ CategoryTheory.coyoneda.obj (Opposite.op Input))`,
      effect: `export const make = <Input, Output, State>(fields: {
/** structure morphism of the coalgebra */
readonly structure: (state: State) => (input: Input) => HKT.Kind<Functor.Id, never, never, never, { readonly output: Output; readonly next: State }>;
}): MealyMachine<Input, Output, State> => of(fields);`,
    },
  },
  {
    name: 'MealyMachine.behavior',
    declaration: 'Falkara.Simulation.MealyMachine.behavior',
    title: 'Behavior',
    description:
      'The behavior of a Mealy machine, which gives from every state upon a stream of inputs the stream of the outputs that the machine gives upon the inputs one after another.',
    typeParameters: ['Input', 'Output', 'State'],
    inputs: [
      {
        name: 'machine',
        type: {
          _tag: 'Declared',
          name: 'MealyMachine',
          arguments: [
            { _tag: 'Variable', name: 'Input' },
            { _tag: 'Variable', name: 'Output' },
            { _tag: 'Variable', name: 'State' },
          ],
        },
      },
    ],
    outputs: [
      { name: 'behavior', type: { _tag: 'Stream', element: { _tag: 'Variable', name: 'Output' } } },
    ],
    parameters: [
      { name: 'state', type: { _tag: 'Variable', name: 'State' } },
      { name: 'inputs', type: { _tag: 'Stream', element: { _tag: 'Variable', name: 'Input' } } },
    ],
    leaf: false,
    delay: false,
    source: {
      lean: `def MealyMachine.behavior {Input Output : Type u} (machine : MealyMachine Input Output)
    (state : machine.V) (inputs : Stream' Input) : Stream' Output :=
  Stream'.mapAccum
    (fun current input ↦
      let step : Input ⟶ Output × machine.V := machine.str current
      let result : Output × machine.V := step input
      (result.1, result.2))
    state inputs`,
      effect: `export interface Behavior {
<Input, Output, State, E = never, R = never>(machine: MealyMachine<Input, Output, State>, state: State, inputs: Stream.Stream<Input, E, R>): Stream.Stream<Output, E, R>;
<Input, Output, State>(machine: MealyMachine<Input, Output, State>, state: State): <E = never, R = never>(inputs: Stream.Stream<Input, E, R>) => Stream.Stream<Output, E, R>;
}`,
    },
  },
  {
    name: 'MealyMachine.steps',
    declaration: 'Falkara.Simulation.MealyMachine.steps',
    title: 'Steps',
    description:
      'The steps of a Mealy machine, which gives from every state upon a stream of inputs the stream of the steps that the machine takes upon the inputs one after another, each an output with the next state, the behavior of the machine whose output is the whole step.',
    typeParameters: ['Input', 'Output', 'State'],
    inputs: [
      {
        name: 'machine',
        type: {
          _tag: 'Declared',
          name: 'MealyMachine',
          arguments: [
            { _tag: 'Variable', name: 'Input' },
            { _tag: 'Variable', name: 'Output' },
            { _tag: 'Variable', name: 'State' },
          ],
        },
      },
    ],
    outputs: [
      {
        name: 'steps',
        type: {
          _tag: 'Stream',
          element: {
            _tag: 'Record',
            name: 'BinaryProductFunctor',
            fields: [
              { name: 'output', type: { _tag: 'Variable', name: 'Output' } },
              { name: 'next', type: { _tag: 'Variable', name: 'State' } },
            ],
          },
        },
      },
    ],
    parameters: [
      { name: 'state', type: { _tag: 'Variable', name: 'State' } },
      { name: 'inputs', type: { _tag: 'Stream', element: { _tag: 'Variable', name: 'Input' } } },
    ],
    leaf: false,
    delay: false,
    source: {
      lean: `def MealyMachine.steps {Input Output : Type u} (machine : MealyMachine Input Output)
    (state : machine.V) (inputs : Stream' Input) :
    Stream' ((CategoryTheory.Limits.Types.binaryProductFunctor.obj Output).obj machine.V) :=
  Stream'.mapAccum
    (fun current input ↦
      let step : Input ⟶ Output × machine.V := machine.str current
      let result : Output × machine.V := step input
      (result, result.2))
    state inputs`,
      effect: `export interface Steps {
<Input, Output, State, E = never, R = never>(machine: MealyMachine<Input, Output, State>, state: State, inputs: Stream.Stream<Input, E, R>): Stream.Stream<{ readonly output: Output; readonly next: State }, E, R>;
<Input, Output, State>(machine: MealyMachine<Input, Output, State>, state: State): <E = never, R = never>(inputs: Stream.Stream<Input, E, R>) => Stream.Stream<{ readonly output: Output; readonly next: State }, E, R>;
}`,
    },
  },
  {
    name: 'MealyMachine.mapOutput',
    declaration: 'Falkara.Simulation.MealyMachine.mapOutput',
    title: 'Map output',
    description:
      'The machine that maps every output of a Mealy machine by a function, upon the state space of the machine.',
    typeParameters: ['Input', 'Output', 'MappedOutput', 'State'],
    inputs: [
      {
        name: 'machine',
        type: {
          _tag: 'Declared',
          name: 'MealyMachine',
          arguments: [
            { _tag: 'Variable', name: 'Input' },
            { _tag: 'Variable', name: 'Output' },
            { _tag: 'Variable', name: 'State' },
          ],
        },
      },
    ],
    outputs: [
      {
        name: 'machine',
        type: {
          _tag: 'Declared',
          name: 'MealyMachine',
          arguments: [
            { _tag: 'Variable', name: 'Input' },
            { _tag: 'Variable', name: 'MappedOutput' },
            { _tag: 'Variable', name: 'State' },
          ],
        },
      },
    ],
    parameters: [
      {
        name: 'f',
        type: {
          _tag: 'Function',
          parameters: [{ _tag: 'Variable', name: 'Output' }],
          result: { _tag: 'Variable', name: 'MappedOutput' },
        },
      },
    ],
    leaf: false,
    delay: false,
    source: {
      lean: `def MealyMachine.mapOutput {Input Output MappedOutput : Type u} {m : Type u → Type u} [Monad m]
    [LawfulMonad m] (machine : MealyMachine Input Output m) (f : (output : Output) → MappedOutput) :
    MealyMachine Input MappedOutput m where
  V := machine.V
  str := TypeCat.ofHom fun state ↦
    let step : Input ⟶ m (Output × machine.V) := machine.str state
    (TypeCat.ofHom fun input ↦
      (fun (result : Output × machine.V) ↦ (f result.1, result.2)) <$> step input :
      Input ⟶ m (MappedOutput × machine.V))`,
      effect: `export interface MapOutput {
<Input, Output, MappedOutput, State>(machine: MealyMachine<Input, Output, State>, f: (output: Output) => MappedOutput): MealyMachine<Input, MappedOutput, State>;
<Output, MappedOutput>(f: (output: Output) => MappedOutput): <Input, State>(machine: MealyMachine<Input, Output, State>) => MealyMachine<Input, MappedOutput, State>;
}`,
    },
  },
  {
    name: 'MealyMachine.mapInput',
    declaration: 'Falkara.Simulation.MealyMachine.mapInput',
    title: 'Map input',
    description:
      'The machine that maps every input by a function before a Mealy machine takes it, upon the state space of the machine.',
    typeParameters: ['Input', 'MappedInput', 'Output', 'State'],
    inputs: [
      {
        name: 'machine',
        type: {
          _tag: 'Declared',
          name: 'MealyMachine',
          arguments: [
            { _tag: 'Variable', name: 'Input' },
            { _tag: 'Variable', name: 'Output' },
            { _tag: 'Variable', name: 'State' },
          ],
        },
      },
    ],
    outputs: [
      {
        name: 'machine',
        type: {
          _tag: 'Declared',
          name: 'MealyMachine',
          arguments: [
            { _tag: 'Variable', name: 'MappedInput' },
            { _tag: 'Variable', name: 'Output' },
            { _tag: 'Variable', name: 'State' },
          ],
        },
      },
    ],
    parameters: [
      {
        name: 'f',
        type: {
          _tag: 'Function',
          parameters: [{ _tag: 'Variable', name: 'MappedInput' }],
          result: { _tag: 'Variable', name: 'Input' },
        },
      },
    ],
    leaf: false,
    delay: false,
    source: {
      lean: `def MealyMachine.mapInput {Input MappedInput Output : Type u} {m : Type u → Type u} [Monad m]
    [LawfulMonad m] (machine : MealyMachine Input Output m) (f : (input : MappedInput) → Input) :
    MealyMachine MappedInput Output m where
  V := machine.V
  str := TypeCat.ofHom fun state ↦
    let step : Input ⟶ m (Output × machine.V) := machine.str state
    (TypeCat.ofHom fun input ↦ step (f input) : MappedInput ⟶ m (Output × machine.V))`,
      effect: `export interface MapInput {
<Input, MappedInput, Output, State>(machine: MealyMachine<Input, Output, State>, f: (input: MappedInput) => Input): MealyMachine<MappedInput, Output, State>;
<Input, MappedInput>(f: (input: MappedInput) => Input): <Output, State>(machine: MealyMachine<Input, Output, State>) => MealyMachine<MappedInput, Output, State>;
}`,
    },
  },
  {
    name: 'MealyMachine.series',
    declaration: 'Falkara.Simulation.MealyMachine.series',
    title: 'Series',
    description:
      'The machine that feeds every output of a Mealy machine into another as its input, upon the pairs of the states of the two machines.',
    typeParameters: ['Input', 'Middle', 'Output', 'FirstState', 'SecondState'],
    inputs: [
      {
        name: 'first',
        type: {
          _tag: 'Declared',
          name: 'MealyMachine',
          arguments: [
            { _tag: 'Variable', name: 'Input' },
            { _tag: 'Variable', name: 'Middle' },
            { _tag: 'Variable', name: 'FirstState' },
          ],
        },
      },
      {
        name: 'second',
        type: {
          _tag: 'Declared',
          name: 'MealyMachine',
          arguments: [
            { _tag: 'Variable', name: 'Middle' },
            { _tag: 'Variable', name: 'Output' },
            { _tag: 'Variable', name: 'SecondState' },
          ],
        },
      },
    ],
    outputs: [
      {
        name: 'machine',
        type: {
          _tag: 'Declared',
          name: 'MealyMachine',
          arguments: [
            { _tag: 'Variable', name: 'Input' },
            { _tag: 'Variable', name: 'Output' },
            {
              _tag: 'Product',
              first: { _tag: 'Variable', name: 'FirstState' },
              second: { _tag: 'Variable', name: 'SecondState' },
            },
          ],
        },
      },
    ],
    parameters: [],
    leaf: false,
    delay: false,
    source: {
      lean: `def MealyMachine.series {Input Middle Output : Type u} {m : Type u → Type u} [Monad m]
    [LawfulMonad m] (first : MealyMachine Input Middle m) (second : MealyMachine Middle Output m) :
    MealyMachine Input Output m where
  V := first.V × second.V
  str := TypeCat.ofHom fun (firstState, secondState) ↦
    let firstStep : Input ⟶ m (Middle × first.V) := first.str firstState
    let secondStep : Middle ⟶ m (Output × second.V) := second.str secondState
    (TypeCat.ofHom fun input ↦
      firstStep input >>= fun (firstResult : Middle × first.V) ↦
        (fun (secondResult : Output × second.V) ↦
          (secondResult.1, firstResult.2, secondResult.2)) <$> secondStep firstResult.1 :
      Input ⟶ m (Output × first.V × second.V))`,
      effect: `export interface Series {
<Input, Middle, Output, FirstState, SecondState>(first: MealyMachine<Input, Middle, FirstState>, second: MealyMachine<Middle, Output, SecondState>): MealyMachine<Input, Output, readonly [FirstState, SecondState]>;
<Middle, Output, SecondState>(second: MealyMachine<Middle, Output, SecondState>): <Input, FirstState>(first: MealyMachine<Input, Middle, FirstState>) => MealyMachine<Input, Output, readonly [FirstState, SecondState]>;
}`,
    },
  },
  {
    name: 'MealyMachine.parallel',
    declaration: 'Falkara.Simulation.MealyMachine.parallel',
    title: 'Parallel',
    description:
      'The machine that runs two Mealy machines side by side, each upon its part of every input, upon the pairs of the states of the two machines.',
    typeParameters: [
      'FirstInput',
      'FirstOutput',
      'SecondInput',
      'SecondOutput',
      'FirstState',
      'SecondState',
    ],
    inputs: [
      {
        name: 'first',
        type: {
          _tag: 'Declared',
          name: 'MealyMachine',
          arguments: [
            { _tag: 'Variable', name: 'FirstInput' },
            { _tag: 'Variable', name: 'FirstOutput' },
            { _tag: 'Variable', name: 'FirstState' },
          ],
        },
      },
      {
        name: 'second',
        type: {
          _tag: 'Declared',
          name: 'MealyMachine',
          arguments: [
            { _tag: 'Variable', name: 'SecondInput' },
            { _tag: 'Variable', name: 'SecondOutput' },
            { _tag: 'Variable', name: 'SecondState' },
          ],
        },
      },
    ],
    outputs: [
      {
        name: 'machine',
        type: {
          _tag: 'Declared',
          name: 'MealyMachine',
          arguments: [
            {
              _tag: 'Product',
              first: { _tag: 'Variable', name: 'FirstInput' },
              second: { _tag: 'Variable', name: 'SecondInput' },
            },
            {
              _tag: 'Product',
              first: { _tag: 'Variable', name: 'FirstOutput' },
              second: { _tag: 'Variable', name: 'SecondOutput' },
            },
            {
              _tag: 'Product',
              first: { _tag: 'Variable', name: 'FirstState' },
              second: { _tag: 'Variable', name: 'SecondState' },
            },
          ],
        },
      },
    ],
    parameters: [],
    leaf: false,
    delay: false,
    source: {
      lean: `def MealyMachine.parallel {FirstInput FirstOutput SecondInput SecondOutput : Type u}
    {m : Type u → Type u} [Monad m] [LawfulMonad m]
    (first : MealyMachine FirstInput FirstOutput m)
    (second : MealyMachine SecondInput SecondOutput m) :
    MealyMachine (FirstInput × SecondInput) (FirstOutput × SecondOutput) m where
  V := first.V × second.V
  str := TypeCat.ofHom fun (firstState, secondState) ↦
    let firstStep : FirstInput ⟶ m (FirstOutput × first.V) := first.str firstState
    let secondStep : SecondInput ⟶ m (SecondOutput × second.V) := second.str secondState
    (TypeCat.ofHom fun (firstInput, secondInput) ↦
      Applicative.map₂
        (fun (firstResult : FirstOutput × first.V) (secondResult : SecondOutput × second.V) ↦
          ((firstResult.1, secondResult.1), firstResult.2, secondResult.2))
        (firstStep firstInput) (secondStep secondInput) :
      FirstInput × SecondInput ⟶ m ((FirstOutput × SecondOutput) × first.V × second.V))`,
      effect: `export interface Parallel {
<FirstInput, FirstOutput, SecondInput, SecondOutput, FirstState, SecondState>(first: MealyMachine<FirstInput, FirstOutput, FirstState>, second: MealyMachine<SecondInput, SecondOutput, SecondState>): MealyMachine<readonly [FirstInput, SecondInput], readonly [FirstOutput, SecondOutput], readonly [FirstState, SecondState]>;
<SecondInput, SecondOutput, SecondState>(second: MealyMachine<SecondInput, SecondOutput, SecondState>): <FirstInput, FirstOutput, FirstState>(first: MealyMachine<FirstInput, FirstOutput, FirstState>) => MealyMachine<readonly [FirstInput, SecondInput], readonly [FirstOutput, SecondOutput], readonly [FirstState, SecondState]>;
}`,
    },
  },
  {
    name: 'MealyMachine.ofFunction',
    declaration: 'Falkara.Simulation.MealyMachine.ofFunction',
    title: 'Of function',
    description:
      'The machine of a function, which gives upon every input the value of the function at the input, upon the type of one state.',
    typeParameters: ['Input', 'Output'],
    inputs: [],
    outputs: [
      {
        name: 'machine',
        type: {
          _tag: 'Declared',
          name: 'MealyMachine',
          arguments: [
            { _tag: 'Variable', name: 'Input' },
            { _tag: 'Variable', name: 'Output' },
            { _tag: 'Unit' },
          ],
        },
      },
    ],
    parameters: [
      {
        name: 'f',
        type: {
          _tag: 'Function',
          parameters: [{ _tag: 'Variable', name: 'Input' }],
          result: { _tag: 'Variable', name: 'Output' },
        },
      },
    ],
    leaf: false,
    delay: false,
    signals: {
      inputs: [{ name: 'input', type: { _tag: 'Variable', name: 'Input' } }],
      outputs: [{ name: 'output', type: { _tag: 'Variable', name: 'Output' } }],
      parameters: [
        {
          name: 'f',
          type: {
            _tag: 'Function',
            parameters: [{ _tag: 'Variable', name: 'Input' }],
            result: { _tag: 'Variable', name: 'Output' },
          },
        },
      ],
    },
    source: {
      lean: `def MealyMachine.ofFunction {Input Output : Type u} {m : Type u → Type u} [Monad m]
    [LawfulMonad m] (f : (input : Input) → Output) : MealyMachine Input Output m where
  V := PUnit
  str := TypeCat.ofHom fun state ↦
    (TypeCat.ofHom fun input ↦ pure (f input, state) : Input ⟶ m (Output × PUnit))`,
      effect: `export type OfFunction = <Input, Output>(f: (input: Input) => Output) => MealyMachine<Input, Output, void>;`,
    },
  },
  {
    name: 'MealyMachine.feedback',
    declaration: 'Falkara.Simulation.MealyMachine.feedback',
    title: 'Feedback',
    description:
      'The machine that feeds the second part of every output of a Mealy machine back as the second part of its next input, upon the pairs of a state of the machine and the value fed back, so the first value fed back is a part of the state that it starts from.',
    typeParameters: ['Input', 'Output', 'Loop', 'State'],
    inputs: [
      {
        name: 'machine',
        type: {
          _tag: 'Declared',
          name: 'MealyMachine',
          arguments: [
            {
              _tag: 'Product',
              first: { _tag: 'Variable', name: 'Input' },
              second: { _tag: 'Variable', name: 'Loop' },
            },
            {
              _tag: 'Product',
              first: { _tag: 'Variable', name: 'Output' },
              second: { _tag: 'Variable', name: 'Loop' },
            },
            { _tag: 'Variable', name: 'State' },
          ],
        },
      },
    ],
    outputs: [
      {
        name: 'machine',
        type: {
          _tag: 'Declared',
          name: 'MealyMachine',
          arguments: [
            { _tag: 'Variable', name: 'Input' },
            { _tag: 'Variable', name: 'Output' },
            {
              _tag: 'Product',
              first: { _tag: 'Variable', name: 'State' },
              second: { _tag: 'Variable', name: 'Loop' },
            },
          ],
        },
      },
    ],
    parameters: [],
    leaf: false,
    delay: false,
    source: {
      lean: `def MealyMachine.feedback {Input Output Loop : Type u} {m : Type u → Type u} [Monad m]
    [LawfulMonad m] (machine : MealyMachine (Input × Loop) (Output × Loop) m) :
    MealyMachine Input Output m where
  V := machine.V × Loop
  str := TypeCat.ofHom fun (state, loop) ↦
    let step : Input × Loop ⟶ m ((Output × Loop) × machine.V) := machine.str state
    (TypeCat.ofHom fun input ↦
      (fun (result : (Output × Loop) × machine.V) ↦ (result.1.1, result.2, result.1.2)) <$>
        step (input, loop) :
      Input ⟶ m (Output × machine.V × Loop))`,
      effect: `export type Feedback = <Input, Output, Loop, State>(machine: MealyMachine<readonly [Input, Loop], readonly [Output, Loop], State>) => MealyMachine<Input, Output, readonly [State, Loop]>;`,
    },
  },
];

/** The plumbing of a diagram of signals, each with the ports and the parameters that the compiler of the checker gives its kind. */
export const plumbing: ReadonlyArray<Palette.Primitive> = [
  {
    name: 'Wiring.input',
    declaration: 'Catalog.Interface.input',
    title: 'Input',
    description:
      'An input of the diagram, which gives at every step the value that the diagram takes.',
    typeParameters: ['Value'],
    inputs: [],
    outputs: [{ name: 'signal', type: { _tag: 'Variable', name: 'Value' } }],
    parameters: [
      { name: 'inputs', type: { _tag: 'Stream', element: { _tag: 'Variable', name: 'Value' } } },
    ],
    leaf: false,
    delay: false,
    source: { lean: ``, effect: `` },
  },
  {
    name: 'Wiring.output',
    declaration: 'Catalog.Interface.output',
    title: 'Output',
    description:
      'An output of the diagram, which gives at every step the value that its signal carries.',
    typeParameters: ['Value'],
    inputs: [{ name: 'signal', type: { _tag: 'Variable', name: 'Value' } }],
    outputs: [],
    parameters: [],
    leaf: false,
    delay: false,
    source: { lean: ``, effect: `` },
  },
  {
    name: 'Wiring.constant',
    declaration: '',
    title: 'Constant',
    description: 'A constant, which gives one value at every step.',
    typeParameters: ['Value'],
    inputs: [],
    outputs: [{ name: 'output', type: { _tag: 'Variable', name: 'Value' } }],
    parameters: [{ name: 'value', type: { _tag: 'Variable', name: 'Value' } }],
    leaf: false,
    delay: false,
    source: { lean: ``, effect: `` },
  },
  {
    name: 'Wiring.delay',
    declaration: '',
    title: 'Delay',
    description:
      'A delay, which gives at every step the value that its input took at the step before.',
    typeParameters: ['Value'],
    inputs: [{ name: 'input', type: { _tag: 'Variable', name: 'Value' } }],
    outputs: [{ name: 'output', type: { _tag: 'Variable', name: 'Value' } }],
    parameters: [{ name: 'initial', type: { _tag: 'Variable', name: 'Value' } }],
    leaf: false,
    delay: true,
    source: { lean: ``, effect: `` },
  },
  {
    name: 'Wiring.pair',
    declaration: 'Prod.mk',
    title: 'Pair',
    description: 'The pair of two signals, their product.',
    typeParameters: ['First', 'Second'],
    inputs: [
      { name: 'first', type: { _tag: 'Variable', name: 'First' } },
      { name: 'second', type: { _tag: 'Variable', name: 'Second' } },
    ],
    outputs: [
      {
        name: 'pair',
        type: {
          _tag: 'Product',
          first: { _tag: 'Variable', name: 'First' },
          second: { _tag: 'Variable', name: 'Second' },
        },
      },
    ],
    parameters: [],
    leaf: false,
    delay: false,
    source: { lean: `(first, second)`, effect: `[first, second] as const` },
  },
  {
    name: 'Wiring.first',
    declaration: 'Prod.fst',
    title: 'First',
    description: 'The first component of a signal that is a pair, its first projection.',
    typeParameters: ['First', 'Second'],
    inputs: [
      {
        name: 'pair',
        type: {
          _tag: 'Product',
          first: { _tag: 'Variable', name: 'First' },
          second: { _tag: 'Variable', name: 'Second' },
        },
      },
    ],
    outputs: [{ name: 'value', type: { _tag: 'Variable', name: 'First' } }],
    parameters: [],
    leaf: false,
    delay: false,
    source: { lean: `pair.1`, effect: `pair[0]` },
  },
  {
    name: 'Wiring.second',
    declaration: 'Prod.snd',
    title: 'Second',
    description: 'The second component of a signal that is a pair, its second projection.',
    typeParameters: ['First', 'Second'],
    inputs: [
      {
        name: 'pair',
        type: {
          _tag: 'Product',
          first: { _tag: 'Variable', name: 'First' },
          second: { _tag: 'Variable', name: 'Second' },
        },
      },
    ],
    outputs: [{ name: 'value', type: { _tag: 'Variable', name: 'Second' } }],
    parameters: [],
    leaf: false,
    delay: false,
    source: { lean: `pair.2`, effect: `pair[1]` },
  },
];

/** The operations upon signals, each its primitive with the structure of Mathlib that it belongs to and the function that computes it, as the target Effect writes it. */
export const operations: ReadonlyArray<Palette.Operation> = [
  {
    primitive: {
      name: 'Operation.abs',
      declaration: 'Catalog.Arithmetic.abs',
      title: 'Abs',
      description: 'The absolute value of a rational number.',
      typeParameters: [],
      inputs: [{ name: 'value', type: { _tag: 'Rational' } }],
      outputs: [{ name: 'output', type: { _tag: 'Rational' } }],
      parameters: [],
      leaf: false,
      delay: false,
      source: { lean: `|value|`, effect: `Rational.max(value, Rational.negate(value))` },
    },
    category: 'field',
    operate: (value: Rational.Rational): Rational.Rational =>
      Rational.max(value, Rational.negate(value)),
  },
  {
    primitive: {
      name: 'Operation.add',
      declaration: 'Catalog.Arithmetic.add',
      title: 'Add',
      description: 'The sum of two rational numbers.',
      typeParameters: [],
      inputs: [
        { name: 'first', type: { _tag: 'Rational' } },
        { name: 'second', type: { _tag: 'Rational' } },
      ],
      outputs: [{ name: 'output', type: { _tag: 'Rational' } }],
      parameters: [],
      leaf: false,
      delay: false,
      source: { lean: `first + second`, effect: `Rational.sum(first, second)` },
    },
    category: 'field',
    operate: (first: Rational.Rational, second: Rational.Rational): Rational.Rational =>
      Rational.sum(first, second),
  },
  {
    primitive: {
      name: 'Operation.divide',
      declaration: 'Catalog.Arithmetic.divide',
      title: 'Divide',
      description: 'The quotient of two rational numbers, which is 0 where the divisor is 0.',
      typeParameters: [],
      inputs: [
        { name: 'first', type: { _tag: 'Rational' } },
        { name: 'second', type: { _tag: 'Rational' } },
      ],
      outputs: [{ name: 'output', type: { _tag: 'Rational' } }],
      parameters: [],
      leaf: false,
      delay: false,
      source: {
        lean: `first / second`,
        effect: `Option.getOrElse(Rational.divide(first, second), Function.constant(Rational.fromBigInt(0n)))`,
      },
    },
    category: 'field',
    operate: (first: Rational.Rational, second: Rational.Rational): Rational.Rational =>
      Option.getOrElse(Rational.divide(first, second), Function.constant(Rational.fromBigInt(0n))),
  },
  {
    primitive: {
      name: 'Operation.logarithm',
      declaration: 'Catalog.Arithmetic.logarithm',
      title: 'Logarithm',
      description:
        'The logarithm of a rational number to an integer base, rounded down to an integer, which is 0 where the number is not positive or the base is less than 2.',
      typeParameters: [],
      inputs: [
        { name: 'base', type: { _tag: 'Integer' } },
        { name: 'value', type: { _tag: 'Rational' } },
      ],
      outputs: [{ name: 'output', type: { _tag: 'Integer' } }],
      parameters: [],
      leaf: false,
      delay: false,
      source: {
        lean: `Int.log base.toNat value`,
        effect: `((base: number, value: Rational.Rational) => base <= 1 ? 0n : globalThis.BigInt(Option.getOrElse(Array.findLast(Array.range(0 - value.denominator.toString(2).length, value.numerator.toString(2).length), (exponent) => Rational.isLessThanOrEqualTo(Rational.powUnsafe(Rational.fromBigInt(globalThis.BigInt(base)), exponent), value)), Function.constant(0))))(globalThis.Number(base < 0n ? 0n : base), value)`,
      },
    },
    category: 'field',
    operate: (base: bigint, value: Rational.Rational): bigint =>
      ((base: number, value: Rational.Rational) =>
        base <= 1
          ? 0n
          : globalThis.BigInt(
              Option.getOrElse(
                Array.findLast(
                  Array.range(
                    0 - value.denominator.toString(2).length,
                    value.numerator.toString(2).length,
                  ),
                  (exponent) =>
                    Rational.isLessThanOrEqualTo(
                      Rational.powUnsafe(Rational.fromBigInt(globalThis.BigInt(base)), exponent),
                      value,
                    ),
                ),
                Function.constant(0),
              ),
            ))(globalThis.Number(base < 0n ? 0n : base), value),
  },
  {
    primitive: {
      name: 'Operation.modulo',
      declaration: 'Catalog.Arithmetic.modulo',
      title: 'Modulo',
      description:
        'The remainder of the division of two integers, at least 0 and less than the absolute value of the divisor, and the dividend where the divisor is 0.',
      typeParameters: [],
      inputs: [
        { name: 'first', type: { _tag: 'Integer' } },
        { name: 'second', type: { _tag: 'Integer' } },
      ],
      outputs: [{ name: 'output', type: { _tag: 'Integer' } }],
      parameters: [],
      leaf: false,
      delay: false,
      source: {
        lean: `first % second`,
        effect: `second === 0n ? first : (first % second < 0n ? first % second + (second < 0n ? 0n - second : second) : first % second)`,
      },
    },
    category: 'field',
    operate: (first: bigint, second: bigint): bigint =>
      second === 0n
        ? first
        : first % second < 0n
          ? (first % second) + (second < 0n ? 0n - second : second)
          : first % second,
  },
  {
    primitive: {
      name: 'Operation.multiply',
      declaration: 'Catalog.Arithmetic.multiply',
      title: 'Multiply',
      description: 'The product of two rational numbers.',
      typeParameters: [],
      inputs: [
        { name: 'first', type: { _tag: 'Rational' } },
        { name: 'second', type: { _tag: 'Rational' } },
      ],
      outputs: [{ name: 'output', type: { _tag: 'Rational' } }],
      parameters: [],
      leaf: false,
      delay: false,
      source: { lean: `first * second`, effect: `Rational.multiply(first, second)` },
    },
    category: 'field',
    operate: (first: Rational.Rational, second: Rational.Rational): Rational.Rational =>
      Rational.multiply(first, second),
  },
  {
    primitive: {
      name: 'Operation.power',
      declaration: 'Catalog.Arithmetic.power',
      title: 'Power',
      description:
        'The power of a rational number to an integer exponent, which is 1 where the exponent is 0, and 0 where the base is 0 and the exponent is negative.',
      typeParameters: [],
      inputs: [
        { name: 'base', type: { _tag: 'Rational' } },
        { name: 'exponent', type: { _tag: 'Integer' } },
      ],
      outputs: [{ name: 'output', type: { _tag: 'Rational' } }],
      parameters: [],
      leaf: false,
      delay: false,
      source: {
        lean: `base ^ exponent`,
        effect: `Option.getOrElse(Rational.pow(base, globalThis.Number(exponent)), Function.constant(Rational.fromBigInt(0n)))`,
      },
    },
    category: 'field',
    operate: (base: Rational.Rational, exponent: bigint): Rational.Rational =>
      Option.getOrElse(
        Rational.pow(base, globalThis.Number(exponent)),
        Function.constant(Rational.fromBigInt(0n)),
      ),
  },
  {
    primitive: {
      name: 'Operation.root',
      declaration: 'Catalog.Arithmetic.root',
      title: 'Root',
      description:
        'The root of a rational number of a degree, rounded down to a number of decimal places, which is 0 where the number is negative or the degree is not positive.',
      typeParameters: [],
      inputs: [
        { name: 'value', type: { _tag: 'Rational' } },
        { name: 'degree', type: { _tag: 'Integer' } },
        { name: 'places', type: { _tag: 'Integer' } },
      ],
      outputs: [{ name: 'output', type: { _tag: 'Rational' } }],
      parameters: [],
      leaf: false,
      delay: false,
      source: {
        lean: `Rat.nthRoot degree places value`,
        effect: `((degree: bigint, places: bigint, value: Rational.Rational) => degree <= 0n || Rational.isNegative(value) ? Rational.fromBigInt(0n) : Rational.multiply(Rational.fromBigInt(BigInt.nthRootUnsafe(((scaled: Rational.Rational) => scaled.numerator / scaled.denominator)(Rational.multiply(value, Rational.powUnsafe(Rational.fromBigInt(10n), globalThis.Number(degree * places)))), globalThis.Number(degree))), Rational.powUnsafe(Rational.fromBigInt(10n), globalThis.Number(0n - places))))(degree, places, value)`,
      },
    },
    category: 'field',
    operate: (value: Rational.Rational, degree: bigint, places: bigint): Rational.Rational =>
      ((degree: bigint, places: bigint, value: Rational.Rational) =>
        degree <= 0n || Rational.isNegative(value)
          ? Rational.fromBigInt(0n)
          : Rational.multiply(
              Rational.fromBigInt(
                BigInt.nthRootUnsafe(
                  ((scaled: Rational.Rational) => scaled.numerator / scaled.denominator)(
                    Rational.multiply(
                      value,
                      Rational.powUnsafe(
                        Rational.fromBigInt(10n),
                        globalThis.Number(degree * places),
                      ),
                    ),
                  ),
                  globalThis.Number(degree),
                ),
              ),
              Rational.powUnsafe(Rational.fromBigInt(10n), globalThis.Number(0n - places)),
            ))(degree, places, value),
  },
  {
    primitive: {
      name: 'Operation.subtract',
      declaration: 'Catalog.Arithmetic.subtract',
      title: 'Subtract',
      description: 'The difference of two rational numbers.',
      typeParameters: [],
      inputs: [
        { name: 'first', type: { _tag: 'Rational' } },
        { name: 'second', type: { _tag: 'Rational' } },
      ],
      outputs: [{ name: 'output', type: { _tag: 'Rational' } }],
      parameters: [],
      leaf: false,
      delay: false,
      source: { lean: `first - second`, effect: `Rational.subtract(first, second)` },
    },
    category: 'field',
    operate: (first: Rational.Rational, second: Rational.Rational): Rational.Rational =>
      Rational.subtract(first, second),
  },
  {
    primitive: {
      name: 'Operation.homothety',
      declaration: 'Catalog.Affine.homothety',
      title: 'Homothety',
      description:
        'The image of a rational number by the homothety of a center and a ratio, which scales its distance from the center by the ratio.',
      typeParameters: [],
      inputs: [
        { name: 'center', type: { _tag: 'Rational' } },
        { name: 'ratio', type: { _tag: 'Rational' } },
        { name: 'point', type: { _tag: 'Rational' } },
      ],
      outputs: [{ name: 'output', type: { _tag: 'Rational' } }],
      parameters: [],
      leaf: false,
      delay: false,
      source: {
        lean: `(AffineMap.homothety center ratio) point`,
        effect: `Rational.sum(Rational.multiply(ratio, Rational.subtract(point, center)), center)`,
      },
    },
    category: 'affine',
    operate: (
      center: Rational.Rational,
      ratio: Rational.Rational,
      point: Rational.Rational,
    ): Rational.Rational =>
      Rational.sum(Rational.multiply(ratio, Rational.subtract(point, center)), center),
  },
  {
    primitive: {
      name: 'Operation.lineMap',
      declaration: 'Catalog.Affine.lineMap',
      title: 'Line map',
      description:
        'The point at a ratio of the way from a first rational number to a second, which is the first at the ratio 0 and the second at the ratio 1.',
      typeParameters: [],
      inputs: [
        { name: 'first', type: { _tag: 'Rational' } },
        { name: 'second', type: { _tag: 'Rational' } },
        { name: 'ratio', type: { _tag: 'Rational' } },
      ],
      outputs: [{ name: 'output', type: { _tag: 'Rational' } }],
      parameters: [],
      leaf: false,
      delay: false,
      source: {
        lean: `(AffineMap.lineMap first second) ratio`,
        effect: `Rational.sum(Rational.multiply(ratio, Rational.subtract(second, first)), first)`,
      },
    },
    category: 'affine',
    operate: (
      first: Rational.Rational,
      second: Rational.Rational,
      ratio: Rational.Rational,
    ): Rational.Rational =>
      Rational.sum(Rational.multiply(ratio, Rational.subtract(second, first)), first),
  },
  {
    primitive: {
      name: 'Operation.midpoint',
      declaration: 'Catalog.Affine.midpoint',
      title: 'Midpoint',
      description: 'The midpoint of two rational numbers.',
      typeParameters: [],
      inputs: [
        { name: 'first', type: { _tag: 'Rational' } },
        { name: 'second', type: { _tag: 'Rational' } },
      ],
      outputs: [{ name: 'output', type: { _tag: 'Rational' } }],
      parameters: [],
      leaf: false,
      delay: false,
      source: {
        lean: `midpoint ℚ first second`,
        effect: `Option.getOrElse(Rational.divide(Rational.sum(first, second), Rational.fromBigInt(2n)), Function.constant(Rational.fromBigInt(0n)))`,
      },
    },
    category: 'affine',
    operate: (first: Rational.Rational, second: Rational.Rational): Rational.Rational =>
      Option.getOrElse(
        Rational.divide(Rational.sum(first, second), Rational.fromBigInt(2n)),
        Function.constant(Rational.fromBigInt(0n)),
      ),
  },
  {
    primitive: {
      name: 'Operation.pointReflection',
      declaration: 'Catalog.Affine.pointReflection',
      title: 'Point reflection',
      description:
        'The reflection of a rational number in a center, which lies as far from the center on its other side.',
      typeParameters: [],
      inputs: [
        { name: 'center', type: { _tag: 'Rational' } },
        { name: 'point', type: { _tag: 'Rational' } },
      ],
      outputs: [{ name: 'output', type: { _tag: 'Rational' } }],
      parameters: [],
      leaf: false,
      delay: false,
      source: {
        lean: `(Equiv.pointReflection center) point`,
        effect: `Rational.sum(Rational.subtract(center, point), center)`,
      },
    },
    category: 'affine',
    operate: (center: Rational.Rational, point: Rational.Rational): Rational.Rational =>
      Rational.sum(Rational.subtract(center, point), center),
  },
  {
    primitive: {
      name: 'Operation.compare',
      declaration: 'Catalog.Order.compare',
      title: 'Compare',
      description:
        'The ordering of two rational numbers, whether the first is less than, equal to, or greater than the second.',
      typeParameters: [],
      inputs: [
        { name: 'first', type: { _tag: 'Rational' } },
        { name: 'second', type: { _tag: 'Rational' } },
      ],
      outputs: [{ name: 'output', type: { _tag: 'Ordering' } }],
      parameters: [],
      leaf: false,
      delay: false,
      source: { lean: `compare first second`, effect: `Rational.Order(first, second)` },
    },
    category: 'order',
    operate: (first: Rational.Rational, second: Rational.Rational): Ordering.Ordering =>
      Rational.Order(first, second),
  },
  {
    primitive: {
      name: 'Operation.maximum',
      declaration: 'Catalog.Order.maximum',
      title: 'Maximum',
      description: 'The greater of two rational numbers, the maximum of their order.',
      typeParameters: [],
      inputs: [
        { name: 'first', type: { _tag: 'Rational' } },
        { name: 'second', type: { _tag: 'Rational' } },
      ],
      outputs: [{ name: 'output', type: { _tag: 'Rational' } }],
      parameters: [],
      leaf: false,
      delay: false,
      source: { lean: `max first second`, effect: `Rational.max(first, second)` },
    },
    category: 'order',
    operate: (first: Rational.Rational, second: Rational.Rational): Rational.Rational =>
      Rational.max(first, second),
  },
  {
    primitive: {
      name: 'Operation.minimum',
      declaration: 'Catalog.Order.minimum',
      title: 'Minimum',
      description: 'The lesser of two rational numbers, the minimum of their order.',
      typeParameters: [],
      inputs: [
        { name: 'first', type: { _tag: 'Rational' } },
        { name: 'second', type: { _tag: 'Rational' } },
      ],
      outputs: [{ name: 'output', type: { _tag: 'Rational' } }],
      parameters: [],
      leaf: false,
      delay: false,
      source: { lean: `min first second`, effect: `Rational.min(first, second)` },
    },
    category: 'order',
    operate: (first: Rational.Rational, second: Rational.Rational): Rational.Rational =>
      Rational.min(first, second),
  },
  {
    primitive: {
      name: 'Operation.equalTo',
      declaration: 'Catalog.Relation.equalTo',
      title: 'Equal to',
      description: 'Whether the first rational number is equal to the second.',
      typeParameters: [],
      inputs: [
        { name: 'first', type: { _tag: 'Rational' } },
        { name: 'second', type: { _tag: 'Rational' } },
      ],
      outputs: [{ name: 'output', type: { _tag: 'Boolean' } }],
      parameters: [],
      leaf: false,
      delay: false,
      source: { lean: `decide (first = second)`, effect: `Rational.equals(first, second)` },
    },
    category: 'relation',
    operate: (first: Rational.Rational, second: Rational.Rational): boolean =>
      Rational.equals(first, second),
  },
  {
    primitive: {
      name: 'Operation.greaterThan',
      declaration: 'Catalog.Relation.greaterThan',
      title: 'Greater than',
      description: 'Whether the first rational number is greater than the second.',
      typeParameters: [],
      inputs: [
        { name: 'first', type: { _tag: 'Rational' } },
        { name: 'second', type: { _tag: 'Rational' } },
      ],
      outputs: [{ name: 'output', type: { _tag: 'Boolean' } }],
      parameters: [],
      leaf: false,
      delay: false,
      source: { lean: `decide (second < first)`, effect: `Rational.isLessThan(second, first)` },
    },
    category: 'relation',
    operate: (first: Rational.Rational, second: Rational.Rational): boolean =>
      Rational.isLessThan(second, first),
  },
  {
    primitive: {
      name: 'Operation.greaterThanOrEqualTo',
      declaration: 'Catalog.Relation.greaterThanOrEqualTo',
      title: 'Greater than or equal to',
      description: 'Whether the first rational number is greater than or equal to the second.',
      typeParameters: [],
      inputs: [
        { name: 'first', type: { _tag: 'Rational' } },
        { name: 'second', type: { _tag: 'Rational' } },
      ],
      outputs: [{ name: 'output', type: { _tag: 'Boolean' } }],
      parameters: [],
      leaf: false,
      delay: false,
      source: {
        lean: `decide (second ≤ first)`,
        effect: `Rational.isLessThanOrEqualTo(second, first)`,
      },
    },
    category: 'relation',
    operate: (first: Rational.Rational, second: Rational.Rational): boolean =>
      Rational.isLessThanOrEqualTo(second, first),
  },
  {
    primitive: {
      name: 'Operation.lessThan',
      declaration: 'Catalog.Relation.lessThan',
      title: 'Less than',
      description: 'Whether the first rational number is less than the second.',
      typeParameters: [],
      inputs: [
        { name: 'first', type: { _tag: 'Rational' } },
        { name: 'second', type: { _tag: 'Rational' } },
      ],
      outputs: [{ name: 'output', type: { _tag: 'Boolean' } }],
      parameters: [],
      leaf: false,
      delay: false,
      source: { lean: `decide (first < second)`, effect: `Rational.isLessThan(first, second)` },
    },
    category: 'relation',
    operate: (first: Rational.Rational, second: Rational.Rational): boolean =>
      Rational.isLessThan(first, second),
  },
  {
    primitive: {
      name: 'Operation.lessThanOrEqualTo',
      declaration: 'Catalog.Relation.lessThanOrEqualTo',
      title: 'Less than or equal to',
      description: 'Whether the first rational number is less than or equal to the second.',
      typeParameters: [],
      inputs: [
        { name: 'first', type: { _tag: 'Rational' } },
        { name: 'second', type: { _tag: 'Rational' } },
      ],
      outputs: [{ name: 'output', type: { _tag: 'Boolean' } }],
      parameters: [],
      leaf: false,
      delay: false,
      source: {
        lean: `decide (first ≤ second)`,
        effect: `Rational.isLessThanOrEqualTo(first, second)`,
      },
    },
    category: 'relation',
    operate: (first: Rational.Rational, second: Rational.Rational): boolean =>
      Rational.isLessThanOrEqualTo(first, second),
  },
  {
    primitive: {
      name: 'Operation.notEqualTo',
      declaration: 'Catalog.Relation.notEqualTo',
      title: 'Not equal to',
      description: 'Whether the first rational number is not equal to the second.',
      typeParameters: [],
      inputs: [
        { name: 'first', type: { _tag: 'Rational' } },
        { name: 'second', type: { _tag: 'Rational' } },
      ],
      outputs: [{ name: 'output', type: { _tag: 'Boolean' } }],
      parameters: [],
      leaf: false,
      delay: false,
      source: { lean: `!decide (first = second)`, effect: `!Rational.equals(first, second)` },
    },
    category: 'relation',
    operate: (first: Rational.Rational, second: Rational.Rational): boolean =>
      !Rational.equals(first, second),
  },
  {
    primitive: {
      name: 'Operation.and',
      declaration: 'Catalog.Logic.and',
      title: 'And',
      description: 'Whether both booleans hold, their conjunction.',
      typeParameters: [],
      inputs: [
        { name: 'first', type: { _tag: 'Boolean' } },
        { name: 'second', type: { _tag: 'Boolean' } },
      ],
      outputs: [{ name: 'output', type: { _tag: 'Boolean' } }],
      parameters: [],
      leaf: false,
      delay: false,
      source: { lean: `min first second`, effect: `first && second` },
    },
    category: 'booleanAlgebra',
    operate: (first: boolean, second: boolean): boolean => first && second,
  },
  {
    primitive: {
      name: 'Operation.difference',
      declaration: 'Catalog.Logic.difference',
      title: 'Difference',
      description: 'Whether the first boolean holds and the second does not, their difference.',
      typeParameters: [],
      inputs: [
        { name: 'first', type: { _tag: 'Boolean' } },
        { name: 'second', type: { _tag: 'Boolean' } },
      ],
      outputs: [{ name: 'output', type: { _tag: 'Boolean' } }],
      parameters: [],
      leaf: false,
      delay: false,
      source: { lean: `first \\ second`, effect: `first && !second` },
    },
    category: 'booleanAlgebra',
    operate: (first: boolean, second: boolean): boolean => first && !second,
  },
  {
    primitive: {
      name: 'Operation.equivalent',
      declaration: 'Catalog.Logic.equivalent',
      title: 'Equivalent',
      description: 'Whether the booleans both hold or neither does, their equivalence.',
      typeParameters: [],
      inputs: [
        { name: 'first', type: { _tag: 'Boolean' } },
        { name: 'second', type: { _tag: 'Boolean' } },
      ],
      outputs: [{ name: 'output', type: { _tag: 'Boolean' } }],
      parameters: [],
      leaf: false,
      delay: false,
      source: { lean: `bihimp first second`, effect: `first === second` },
    },
    category: 'booleanAlgebra',
    operate: (first: boolean, second: boolean): boolean => first === second,
  },
  {
    primitive: {
      name: 'Operation.exclusiveOr',
      declaration: 'Catalog.Logic.exclusiveOr',
      title: 'Exclusive or',
      description: 'Whether exactly one of the booleans holds, their exclusive or.',
      typeParameters: [],
      inputs: [
        { name: 'first', type: { _tag: 'Boolean' } },
        { name: 'second', type: { _tag: 'Boolean' } },
      ],
      outputs: [{ name: 'output', type: { _tag: 'Boolean' } }],
      parameters: [],
      leaf: false,
      delay: false,
      source: { lean: `symmDiff first second`, effect: `first !== second` },
    },
    category: 'booleanAlgebra',
    operate: (first: boolean, second: boolean): boolean => first !== second,
  },
  {
    primitive: {
      name: 'Operation.implies',
      declaration: 'Catalog.Logic.implies',
      title: 'Implies',
      description: 'Whether the first boolean implies the second, their material implication.',
      typeParameters: [],
      inputs: [
        { name: 'first', type: { _tag: 'Boolean' } },
        { name: 'second', type: { _tag: 'Boolean' } },
      ],
      outputs: [{ name: 'output', type: { _tag: 'Boolean' } }],
      parameters: [],
      leaf: false,
      delay: false,
      source: { lean: `first ⇨ second`, effect: `!first || second` },
    },
    category: 'booleanAlgebra',
    operate: (first: boolean, second: boolean): boolean => !first || second,
  },
  {
    primitive: {
      name: 'Operation.not',
      declaration: 'Catalog.Logic.not',
      title: 'Not',
      description: 'Whether a boolean does not hold, its negation.',
      typeParameters: [],
      inputs: [{ name: 'value', type: { _tag: 'Boolean' } }],
      outputs: [{ name: 'output', type: { _tag: 'Boolean' } }],
      parameters: [],
      leaf: false,
      delay: false,
      source: { lean: `valueᶜ`, effect: `!value` },
    },
    category: 'booleanAlgebra',
    operate: (value: boolean): boolean => !value,
  },
  {
    primitive: {
      name: 'Operation.or',
      declaration: 'Catalog.Logic.or',
      title: 'Or',
      description: 'Whether either boolean holds, their disjunction.',
      typeParameters: [],
      inputs: [
        { name: 'first', type: { _tag: 'Boolean' } },
        { name: 'second', type: { _tag: 'Boolean' } },
      ],
      outputs: [{ name: 'output', type: { _tag: 'Boolean' } }],
      parameters: [],
      leaf: false,
      delay: false,
      source: { lean: `max first second`, effect: `first || second` },
    },
    category: 'booleanAlgebra',
    operate: (first: boolean, second: boolean): boolean => first || second,
  },
  {
    primitive: {
      name: 'Operation.cases',
      declaration: 'Catalog.Conditional.cases',
      title: 'Cases',
      description:
        'The first of three rational numbers where an ordering is less than, the second where it is equal to, and the third where it is greater than.',
      typeParameters: [],
      inputs: [
        { name: 'ordering', type: { _tag: 'Ordering' } },
        { name: 'less', type: { _tag: 'Rational' } },
        { name: 'equal', type: { _tag: 'Rational' } },
        { name: 'greater', type: { _tag: 'Rational' } },
      ],
      outputs: [{ name: 'output', type: { _tag: 'Rational' } }],
      parameters: [],
      leaf: false,
      delay: false,
      source: {
        lean: `Ordering.casesOn ordering less equal greater`,
        effect: `ordering === -1 ? less : (ordering === 0 ? equal : greater)`,
      },
    },
    category: 'conditional',
    operate: (
      ordering: Ordering.Ordering,
      less: Rational.Rational,
      equal: Rational.Rational,
      greater: Rational.Rational,
    ): Rational.Rational => (ordering === -1 ? less : ordering === 0 ? equal : greater),
  },
  {
    primitive: {
      name: 'Operation.if',
      declaration: 'Catalog.Conditional.if',
      title: 'If',
      description:
        'The first of two rational numbers where a condition holds, and the second where it does not.',
      typeParameters: [],
      inputs: [
        { name: 'condition', type: { _tag: 'Boolean' } },
        { name: 'then', type: { _tag: 'Rational' } },
        { name: 'else', type: { _tag: 'Rational' } },
      ],
      outputs: [{ name: 'output', type: { _tag: 'Rational' } }],
      parameters: [],
      leaf: false,
      delay: false,
      source: { lean: `bif condition then «then» else «else»`, effect: `condition ? then : else_` },
    },
    category: 'conditional',
    operate: (
      condition: boolean,
      then: Rational.Rational,
      else_: Rational.Rational,
    ): Rational.Rational => (condition ? then : else_),
  },
];

/** The derived forms of a diagram of signals, each its primitive with the diagram that its box stands for, which the checker unfolds before it compiles a design. */
export const derived: ReadonlyArray<Palette.Derived> = [
  {
    primitive: {
      name: 'Derived.accumulator',
      declaration: '',
      title: 'Accumulator',
      description: 'The running sum of a signal of rational numbers, from 0.',
      typeParameters: [],
      inputs: [{ name: 'input', type: { _tag: 'Rational' } }],
      outputs: [{ name: 'output', type: { _tag: 'Rational' } }],
      parameters: [],
      leaf: false,
      delay: false,
      source: { lean: ``, effect: `` },
    },
    boxes: [
      { id: 'input', primitive: 'Wiring.input', values: {} },
      {
        id: 'previous',
        primitive: 'Wiring.delay',
        values: { initial: { numerator: '0', denominator: '1' } },
      },
      { id: 'sum', primitive: 'Operation.add', values: {} },
      { id: 'output', primitive: 'Wiring.output', values: {} },
    ],
    wires: [
      { from: { box: 'input', port: 'signal' }, to: { box: 'sum', port: 'first' } },
      { from: { box: 'previous', port: 'output' }, to: { box: 'sum', port: 'second' } },
      { from: { box: 'sum', port: 'output' }, to: { box: 'output', port: 'signal' } },
      { from: { box: 'sum', port: 'output' }, to: { box: 'previous', port: 'input' } },
    ],
  },
  {
    primitive: {
      name: 'Derived.nand',
      declaration: '',
      title: 'Nand',
      description: 'Whether two booleans do not both hold, the negation of their conjunction.',
      typeParameters: [],
      inputs: [
        { name: 'first', type: { _tag: 'Boolean' } },
        { name: 'second', type: { _tag: 'Boolean' } },
      ],
      outputs: [{ name: 'output', type: { _tag: 'Boolean' } }],
      parameters: [],
      leaf: false,
      delay: false,
      source: { lean: ``, effect: `` },
    },
    boxes: [
      { id: 'first', primitive: 'Wiring.input', values: {} },
      { id: 'second', primitive: 'Wiring.input', values: {} },
      { id: 'operation', primitive: 'Operation.and', values: {} },
      { id: 'negation', primitive: 'Operation.not', values: {} },
      { id: 'output', primitive: 'Wiring.output', values: {} },
    ],
    wires: [
      { from: { box: 'first', port: 'signal' }, to: { box: 'operation', port: 'first' } },
      { from: { box: 'second', port: 'signal' }, to: { box: 'operation', port: 'second' } },
      { from: { box: 'operation', port: 'output' }, to: { box: 'negation', port: 'value' } },
      { from: { box: 'negation', port: 'output' }, to: { box: 'output', port: 'signal' } },
    ],
  },
  {
    primitive: {
      name: 'Derived.nor',
      declaration: '',
      title: 'Nor',
      description: 'Whether neither of two booleans holds, the negation of their disjunction.',
      typeParameters: [],
      inputs: [
        { name: 'first', type: { _tag: 'Boolean' } },
        { name: 'second', type: { _tag: 'Boolean' } },
      ],
      outputs: [{ name: 'output', type: { _tag: 'Boolean' } }],
      parameters: [],
      leaf: false,
      delay: false,
      source: { lean: ``, effect: `` },
    },
    boxes: [
      { id: 'first', primitive: 'Wiring.input', values: {} },
      { id: 'second', primitive: 'Wiring.input', values: {} },
      { id: 'operation', primitive: 'Operation.or', values: {} },
      { id: 'negation', primitive: 'Operation.not', values: {} },
      { id: 'output', primitive: 'Wiring.output', values: {} },
    ],
    wires: [
      { from: { box: 'first', port: 'signal' }, to: { box: 'operation', port: 'first' } },
      { from: { box: 'second', port: 'signal' }, to: { box: 'operation', port: 'second' } },
      { from: { box: 'operation', port: 'output' }, to: { box: 'negation', port: 'value' } },
      { from: { box: 'negation', port: 'output' }, to: { box: 'output', port: 'signal' } },
    ],
  },
  {
    primitive: {
      name: 'Derived.multiplexer',
      declaration: '',
      title: 'Multiplexer',
      description: 'The first bit where the selector holds, and the second where it does not.',
      typeParameters: [],
      inputs: [
        { name: 'selector', type: { _tag: 'Boolean' } },
        { name: 'first', type: { _tag: 'Boolean' } },
        { name: 'second', type: { _tag: 'Boolean' } },
      ],
      outputs: [{ name: 'output', type: { _tag: 'Boolean' } }],
      parameters: [],
      leaf: false,
      delay: false,
      source: { lean: ``, effect: `` },
    },
    boxes: [
      { id: 'selector', primitive: 'Wiring.input', values: {} },
      { id: 'first', primitive: 'Wiring.input', values: {} },
      { id: 'second', primitive: 'Wiring.input', values: {} },
      { id: 'negation', primitive: 'Operation.not', values: {} },
      { id: 'chosen', primitive: 'Operation.and', values: {} },
      { id: 'otherwise', primitive: 'Operation.and', values: {} },
      { id: 'or', primitive: 'Operation.or', values: {} },
      { id: 'output', primitive: 'Wiring.output', values: {} },
    ],
    wires: [
      { from: { box: 'selector', port: 'signal' }, to: { box: 'negation', port: 'value' } },
      { from: { box: 'selector', port: 'signal' }, to: { box: 'chosen', port: 'first' } },
      { from: { box: 'first', port: 'signal' }, to: { box: 'chosen', port: 'second' } },
      { from: { box: 'negation', port: 'output' }, to: { box: 'otherwise', port: 'first' } },
      { from: { box: 'second', port: 'signal' }, to: { box: 'otherwise', port: 'second' } },
      { from: { box: 'chosen', port: 'output' }, to: { box: 'or', port: 'first' } },
      { from: { box: 'otherwise', port: 'output' }, to: { box: 'or', port: 'second' } },
      { from: { box: 'or', port: 'output' }, to: { box: 'output', port: 'signal' } },
    ],
  },
  {
    primitive: {
      name: 'Derived.halfAdder',
      declaration: '',
      title: 'Half adder',
      description: 'The sum bit and the carry bit of two bits.',
      typeParameters: [],
      inputs: [
        { name: 'first', type: { _tag: 'Boolean' } },
        { name: 'second', type: { _tag: 'Boolean' } },
      ],
      outputs: [
        { name: 'sum', type: { _tag: 'Boolean' } },
        { name: 'carry', type: { _tag: 'Boolean' } },
      ],
      parameters: [],
      leaf: false,
      delay: false,
      source: { lean: ``, effect: `` },
    },
    boxes: [
      { id: 'first', primitive: 'Wiring.input', values: {} },
      { id: 'second', primitive: 'Wiring.input', values: {} },
      { id: 'exclusiveOr', primitive: 'Operation.exclusiveOr', values: {} },
      { id: 'and', primitive: 'Operation.and', values: {} },
      { id: 'sum', primitive: 'Wiring.output', values: {} },
      { id: 'carry', primitive: 'Wiring.output', values: {} },
    ],
    wires: [
      { from: { box: 'first', port: 'signal' }, to: { box: 'exclusiveOr', port: 'first' } },
      { from: { box: 'second', port: 'signal' }, to: { box: 'exclusiveOr', port: 'second' } },
      { from: { box: 'first', port: 'signal' }, to: { box: 'and', port: 'first' } },
      { from: { box: 'second', port: 'signal' }, to: { box: 'and', port: 'second' } },
      { from: { box: 'exclusiveOr', port: 'output' }, to: { box: 'sum', port: 'signal' } },
      { from: { box: 'and', port: 'output' }, to: { box: 'carry', port: 'signal' } },
    ],
  },
  {
    primitive: {
      name: 'Derived.fullAdder',
      declaration: '',
      title: 'Full adder',
      description: 'The sum bit and the carry bit of two bits and a carry bit.',
      typeParameters: [],
      inputs: [
        { name: 'first', type: { _tag: 'Boolean' } },
        { name: 'second', type: { _tag: 'Boolean' } },
        { name: 'carryIn', type: { _tag: 'Boolean' } },
      ],
      outputs: [
        { name: 'sum', type: { _tag: 'Boolean' } },
        { name: 'carryOut', type: { _tag: 'Boolean' } },
      ],
      parameters: [],
      leaf: false,
      delay: false,
      source: { lean: ``, effect: `` },
    },
    boxes: [
      { id: 'first', primitive: 'Wiring.input', values: {} },
      { id: 'second', primitive: 'Wiring.input', values: {} },
      { id: 'carryIn', primitive: 'Wiring.input', values: {} },
      { id: 'bits', primitive: 'Derived.halfAdder', values: {} },
      { id: 'withCarry', primitive: 'Derived.halfAdder', values: {} },
      { id: 'or', primitive: 'Operation.or', values: {} },
      { id: 'sum', primitive: 'Wiring.output', values: {} },
      { id: 'carryOut', primitive: 'Wiring.output', values: {} },
    ],
    wires: [
      { from: { box: 'first', port: 'signal' }, to: { box: 'bits', port: 'first' } },
      { from: { box: 'second', port: 'signal' }, to: { box: 'bits', port: 'second' } },
      { from: { box: 'bits', port: 'sum' }, to: { box: 'withCarry', port: 'first' } },
      { from: { box: 'carryIn', port: 'signal' }, to: { box: 'withCarry', port: 'second' } },
      { from: { box: 'bits', port: 'carry' }, to: { box: 'or', port: 'first' } },
      { from: { box: 'withCarry', port: 'carry' }, to: { box: 'or', port: 'second' } },
      { from: { box: 'withCarry', port: 'sum' }, to: { box: 'sum', port: 'signal' } },
      { from: { box: 'or', port: 'output' }, to: { box: 'carryOut', port: 'signal' } },
    ],
  },
];

/** The declarations of the theory that a library may export, each with the module of the package that the library places it in and the declarations among them that it names, which its box in the frame of the library takes a wire from. */
export const declarations: ReadonlyArray<Palette.Declaration> = [
  {
    declaration: 'CategoryTheory.Endofunctor.Coalgebra',
    module: 'Coalgebra',
    catalog: 'System',
    title: 'Coalgebra',
    description:
      'A system that gives from every state its next step, in the shape that its endofunctor sets.',
    mathlib: 'A coalgebra of an endofunctor; `str` stands for "structure morphism" ',
    source: 'Mathlib',
    kind: 'type',
    subkind: 'bundled',
    references: ['CategoryTheory.Functor'],
    design: {
      declaration: 'CategoryTheory.Endofunctor.Coalgebra',
      documentation:
        'A system that gives from every state its next step, in the shape that its endofunctor sets.',
      clauses: [
        { binder: 'F', name: 'Endofunctor' },
        { binder: 'V', name: 'State', documentation: 'carrier of the coalgebra' },
        { binder: 'str', name: 'structure', documentation: 'structure morphism of the coalgebra' },
      ],
    },
  },
  {
    declaration: 'Falkara.Simulation.DeterministicAutomaton',
    module: 'Coalgebra/DeterministicAutomaton',
    title: 'DeterministicAutomaton',
    description:
      'A deterministic automaton, which gives from every state an output and the next state upon every input in a monad.',
    source: 'Falkara',
    kind: 'type',
    subkind: 'bundled',
    references: [
      'CategoryTheory.Endofunctor.Coalgebra',
      'CategoryTheory.Limits.Types.binaryProductFunctor',
      'Falkara.Simulation.EffectFunctor',
      'CategoryTheory.coyoneda',
    ],
    design: {
      declaration: 'Falkara.Simulation.DeterministicAutomaton',
      documentation:
        'A deterministic automaton, which gives from every state an output and the next state upon every input in a monad.',
      clauses: [{ binder: 'm', name: 'Monad' }],
    },
  },
  {
    declaration: 'Falkara.Simulation.DeterministicAutomaton.behavior',
    module: 'Coalgebra/DeterministicAutomaton',
    title: 'behavior',
    description:
      'The behavior of a deterministic automaton, which gives from every state upon a stream of inputs the stream of the outputs of the state and of every state that the inputs lead to one after another.',
    source: 'Falkara',
    kind: 'function',
    references: ['Falkara.Simulation.DeterministicAutomaton'],
    design: {
      declaration: 'Falkara.Simulation.DeterministicAutomaton.behavior',
      documentation:
        'The behavior of a deterministic automaton, which gives from every state upon a stream of inputs the stream of the outputs of the state and of every state that the inputs lead to one after another.',
    },
  },
  {
    declaration: 'Falkara.Simulation.DeterministicAutomaton.mapOutput',
    module: 'Coalgebra/DeterministicAutomaton',
    title: 'mapOutput',
    description:
      'The automaton that maps every output of a deterministic automaton by a function, upon the state space of the automaton.',
    source: 'Falkara',
    kind: 'function',
    references: ['Falkara.Simulation.DeterministicAutomaton'],
    design: {
      declaration: 'Falkara.Simulation.DeterministicAutomaton.mapOutput',
      documentation:
        'The automaton that maps every output of a deterministic automaton by a function, upon the state space of the automaton.',
      clauses: [{ binder: 'm', name: 'Monad' }],
    },
  },
  {
    declaration: 'Falkara.Simulation.DeterministicAutomaton.mapInput',
    module: 'Coalgebra/DeterministicAutomaton',
    title: 'mapInput',
    description:
      'The automaton that maps every input by a function before a deterministic automaton takes it, upon the state space of the automaton.',
    source: 'Falkara',
    kind: 'function',
    references: ['Falkara.Simulation.DeterministicAutomaton'],
    design: {
      declaration: 'Falkara.Simulation.DeterministicAutomaton.mapInput',
      documentation:
        'The automaton that maps every input by a function before a deterministic automaton takes it, upon the state space of the automaton.',
      clauses: [{ binder: 'm', name: 'Monad' }],
    },
  },
  {
    declaration: 'Falkara.Simulation.DeterministicAutomaton.toMealyMachine',
    module: 'Coalgebra/DeterministicAutomaton',
    title: 'toMealyMachine',
    description:
      'The Mealy machine that a deterministic automaton runs as, which gives upon every input the output of the state and the state that the input leads to, upon the state space of the automaton.',
    source: 'Falkara',
    kind: 'function',
    references: ['Falkara.Simulation.DeterministicAutomaton', 'Falkara.Simulation.MealyMachine'],
    design: {
      declaration: 'Falkara.Simulation.DeterministicAutomaton.toMealyMachine',
      documentation:
        'The Mealy machine that a deterministic automaton runs as, which gives upon every input the output of the state and the state that the input leads to, upon the state space of the automaton.',
      derived: [
        {
          role: 'effect',
          documentation:
            'The Mealy machine that a deterministic automaton whose every transition is an effect runs as, which gives upon every input the output of the state and the state that the input leads to, upon the state space of the automaton.',
        },
      ],
    },
  },
  {
    declaration: 'Falkara.Simulation.DeterministicAutomaton.behaviorM',
    module: 'Coalgebra/DeterministicAutomaton',
    title: 'behaviorM',
    description:
      'The behavior of a deterministic automaton in a monad, which gives from every state upon a stream of inputs the stream in the monad of the outputs of the state and of every state that the inputs lead to one after another.',
    source: 'Falkara',
    kind: 'function',
    references: ['Falkara.Simulation.DeterministicAutomaton'],
    design: {
      declaration: 'Falkara.Simulation.DeterministicAutomaton.behaviorM',
      documentation:
        'The behavior of a deterministic automaton in a monad, which gives from every state upon a stream of inputs the stream in the monad of the outputs of the state and of every state that the inputs lead to one after another.',
      derived: [
        {
          role: 'effect',
          documentation:
            'The behavior of a deterministic automaton whose every transition is an effect, which gives from every state upon a stream of inputs the stream of the outputs of the state and of every state that the inputs lead to one after another, and fails where a transition or the inputs fail.',
        },
      ],
    },
  },
  {
    declaration: 'Falkara.Simulation.DeterministicAutomaton.behaviorM_mapOutput',
    module: 'Coalgebra/DeterministicAutomaton',
    title: 'behaviorM_mapOutput',
    description:
      'In every lawful monad, the behavior of the automaton that maps every output of a deterministic automaton maps every output of the behavior of the automaton.',
    source: 'Falkara',
    kind: 'theorem',
    references: [
      'Falkara.Simulation.DeterministicAutomaton.mapOutput',
      'Falkara.Simulation.DeterministicAutomaton.behaviorM',
    ],
    design: {
      declaration: 'Falkara.Simulation.DeterministicAutomaton.behaviorM_mapOutput',
      documentation:
        'In every lawful monad, the behavior of the automaton that maps every output of a deterministic automaton maps every output of the behavior of the automaton.',
    },
  },
  {
    declaration: 'Falkara.Simulation.DeterministicAutomaton.behaviorM_mapInput',
    module: 'Coalgebra/DeterministicAutomaton',
    title: 'behaviorM_mapInput',
    description:
      'In every lawful monad, the behavior of the automaton that maps every input of a deterministic automaton is the behavior of the automaton upon the mapped inputs.',
    source: 'Falkara',
    kind: 'theorem',
    references: [
      'Falkara.Simulation.DeterministicAutomaton.mapInput',
      'Falkara.Simulation.DeterministicAutomaton.behaviorM',
    ],
    design: {
      declaration: 'Falkara.Simulation.DeterministicAutomaton.behaviorM_mapInput',
      documentation:
        'In every lawful monad, the behavior of the automaton that maps every input of a deterministic automaton is the behavior of the automaton upon the mapped inputs.',
    },
  },
  {
    declaration: 'Falkara.Simulation.DeterministicAutomaton.behavior_eq',
    module: 'Coalgebra/DeterministicAutomaton',
    title: 'behavior_eq',
    description:
      'The behavior of a deterministic automaton at a state upon a stream of inputs opens with the output of the state and goes on with the behavior at the state that the first input leads to upon the rest of the inputs.',
    source: 'Falkara',
    kind: 'theorem',
    references: ['Falkara.Simulation.DeterministicAutomaton.behavior'],
    design: {
      declaration: 'Falkara.Simulation.DeterministicAutomaton.behavior_eq',
      documentation:
        'The behavior of a deterministic automaton at a state upon a stream of inputs opens with the output of the state and goes on with the behavior at the state that the first input leads to upon the rest of the inputs.',
    },
  },
  {
    declaration: 'Falkara.Simulation.DeterministicAutomaton.behavior_mapOutput',
    module: 'Coalgebra/DeterministicAutomaton',
    title: 'behavior_mapOutput',
    description:
      'The behavior of the automaton that maps every output of a deterministic automaton maps every output of the behavior of the automaton.',
    source: 'Falkara',
    kind: 'theorem',
    references: [
      'Falkara.Simulation.DeterministicAutomaton.behavior',
      'Falkara.Simulation.DeterministicAutomaton.mapOutput',
    ],
    design: {
      declaration: 'Falkara.Simulation.DeterministicAutomaton.behavior_mapOutput',
      documentation:
        'The behavior of the automaton that maps every output of a deterministic automaton maps every output of the behavior of the automaton.',
    },
  },
  {
    declaration: 'Falkara.Simulation.DeterministicAutomaton.behavior_mapInput',
    module: 'Coalgebra/DeterministicAutomaton',
    title: 'behavior_mapInput',
    description:
      'The behavior of the automaton that maps every input before a deterministic automaton takes it is the behavior of the automaton upon the mapped inputs.',
    source: 'Falkara',
    kind: 'theorem',
    references: [
      'Falkara.Simulation.DeterministicAutomaton.behavior',
      'Falkara.Simulation.DeterministicAutomaton.mapInput',
    ],
    design: {
      declaration: 'Falkara.Simulation.DeterministicAutomaton.behavior_mapInput',
      documentation:
        'The behavior of the automaton that maps every input before a deterministic automaton takes it is the behavior of the automaton upon the mapped inputs.',
    },
  },
  {
    declaration: 'Falkara.Simulation.DeterministicAutomaton.behavior_toMealyMachine',
    module: 'Coalgebra/DeterministicAutomaton',
    title: 'behavior_toMealyMachine',
    description:
      'The Mealy machine of a deterministic automaton behaves upon every stream of inputs as the automaton.',
    source: 'Falkara',
    kind: 'theorem',
    references: [
      'Falkara.Simulation.DeterministicAutomaton.behavior',
      'Falkara.Simulation.DeterministicAutomaton.toMealyMachine',
      'Falkara.Simulation.MealyMachine.behavior',
    ],
    design: {
      declaration: 'Falkara.Simulation.DeterministicAutomaton.behavior_toMealyMachine',
      documentation:
        'The Mealy machine of a deterministic automaton behaves upon every stream of inputs as the automaton.',
    },
  },
  {
    declaration: 'Falkara.Simulation.MealyMachine',
    module: 'Coalgebra/MealyMachine',
    title: 'MealyMachine',
    description:
      'A Mealy machine, which gives from every state upon every input an output and the next state in a monad.',
    source: 'Falkara',
    kind: 'type',
    subkind: 'bundled',
    references: [
      'CategoryTheory.Endofunctor.Coalgebra',
      'CategoryTheory.Limits.Types.binaryProductFunctor',
      'Falkara.Simulation.EffectFunctor',
      'CategoryTheory.coyoneda',
    ],
    design: {
      declaration: 'Falkara.Simulation.MealyMachine',
      documentation:
        'A Mealy machine, which gives from every state upon every input an output and the next state in a monad.',
      clauses: [{ binder: 'm', name: 'Monad' }],
    },
  },
  {
    declaration: 'Falkara.Simulation.MealyMachine.behavior',
    module: 'Coalgebra/MealyMachine',
    title: 'behavior',
    description:
      'The behavior of a Mealy machine, which gives from every state upon a stream of inputs the stream of the outputs that the machine gives upon the inputs one after another.',
    source: 'Falkara',
    kind: 'function',
    references: ['Falkara.Simulation.MealyMachine'],
    design: {
      declaration: 'Falkara.Simulation.MealyMachine.behavior',
      documentation:
        'The behavior of a Mealy machine, which gives from every state upon a stream of inputs the stream of the outputs that the machine gives upon the inputs one after another.',
    },
  },
  {
    declaration: 'Falkara.Simulation.MealyMachine.steps',
    module: 'Coalgebra/MealyMachine',
    title: 'steps',
    description:
      'The steps of a Mealy machine, which gives from every state upon a stream of inputs the stream of the steps that the machine takes upon the inputs one after another, each an output with the next state, the behavior of the machine whose output is the whole step.',
    source: 'Falkara',
    kind: 'function',
    references: ['Falkara.Simulation.MealyMachine'],
    design: {
      declaration: 'Falkara.Simulation.MealyMachine.steps',
      documentation:
        'The steps of a Mealy machine, which gives from every state upon a stream of inputs the stream of the steps that the machine takes upon the inputs one after another, each an output with the next state, the behavior of the machine whose output is the whole step.',
    },
  },
  {
    declaration: 'Falkara.Simulation.MealyMachine.mapOutput',
    module: 'Coalgebra/MealyMachine',
    title: 'mapOutput',
    description:
      'The machine that maps every output of a Mealy machine by a function, upon the state space of the machine.',
    source: 'Falkara',
    kind: 'function',
    references: ['Falkara.Simulation.MealyMachine'],
    design: {
      declaration: 'Falkara.Simulation.MealyMachine.mapOutput',
      documentation:
        'The machine that maps every output of a Mealy machine by a function, upon the state space of the machine.',
      derived: [
        {
          role: 'effect',
          documentation:
            'The machine that maps every output of a Mealy machine whose every step is an effect by a function, upon the state space of the machine.',
        },
      ],
    },
  },
  {
    declaration: 'Falkara.Simulation.MealyMachine.mapInput',
    module: 'Coalgebra/MealyMachine',
    title: 'mapInput',
    description:
      'The machine that maps every input by a function before a Mealy machine takes it, upon the state space of the machine.',
    source: 'Falkara',
    kind: 'function',
    references: ['Falkara.Simulation.MealyMachine'],
    design: {
      declaration: 'Falkara.Simulation.MealyMachine.mapInput',
      documentation:
        'The machine that maps every input by a function before a Mealy machine takes it, upon the state space of the machine.',
      clauses: [{ binder: 'm', name: 'Monad' }],
    },
  },
  {
    declaration: 'Falkara.Simulation.MealyMachine.series',
    module: 'Coalgebra/MealyMachine',
    title: 'series',
    description:
      'The machine that feeds every output of a Mealy machine into another as its input, upon the pairs of the states of the two machines.',
    source: 'Falkara',
    kind: 'function',
    references: ['Falkara.Simulation.MealyMachine'],
    design: {
      declaration: 'Falkara.Simulation.MealyMachine.series',
      documentation:
        'The machine that feeds every output of a Mealy machine into another as its input, upon the pairs of the states of the two machines.',
      derived: [
        {
          role: 'effect',
          documentation:
            'The machine that feeds every output of a Mealy machine whose every step is an effect into another as its input, upon the pairs of the states of the two machines, running the effect of the first machine before the effect of the second.',
        },
      ],
    },
  },
  {
    declaration: 'Falkara.Simulation.MealyMachine.parallel',
    module: 'Coalgebra/MealyMachine',
    title: 'parallel',
    description:
      'The machine that runs two Mealy machines side by side, each upon its part of every input, upon the pairs of the states of the two machines.',
    source: 'Falkara',
    kind: 'function',
    references: ['Falkara.Simulation.MealyMachine'],
    design: {
      declaration: 'Falkara.Simulation.MealyMachine.parallel',
      documentation:
        'The machine that runs two Mealy machines side by side, each upon its part of every input, upon the pairs of the states of the two machines.',
      derived: [
        {
          role: 'effect',
          documentation:
            'The machine that runs two Mealy machines whose every step is an effect side by side, each upon its part of every input, upon the pairs of the states of the two machines, running the effect of the first machine before the effect of the second.',
        },
      ],
    },
  },
  {
    declaration: 'Falkara.Simulation.MealyMachine.ofFunction',
    module: 'Coalgebra/MealyMachine',
    title: 'ofFunction',
    description:
      'The machine of a function, which gives upon every input the value of the function at the input, upon the type of one state.',
    source: 'Falkara',
    kind: 'function',
    references: ['Falkara.Simulation.MealyMachine'],
    design: {
      declaration: 'Falkara.Simulation.MealyMachine.ofFunction',
      documentation:
        'The machine of a function, which gives upon every input the value of the function at the input, upon the type of one state.',
      derived: [
        {
          role: 'effect',
          documentation:
            'The machine whose every step is an effect that gives upon every input the value of a function at the input and fails with nothing, upon a state that holds nothing.',
        },
      ],
    },
  },
  {
    declaration: 'Falkara.Simulation.MealyMachine.identity',
    module: 'Coalgebra/MealyMachine',
    title: 'identity',
    description:
      'The identity machine, which gives every input as its output, the machine of the identity function.',
    source: 'Falkara',
    kind: 'function',
    references: ['Falkara.Simulation.MealyMachine'],
    design: {
      declaration: 'Falkara.Simulation.MealyMachine.identity',
      documentation:
        'The identity machine, which gives every input as its output, the machine of the identity function.',
      derived: [
        {
          role: 'effect',
          documentation:
            'The machine whose every step is an effect that gives every input as its output and fails with nothing, upon a state that holds nothing.',
        },
      ],
    },
  },
  {
    declaration: 'Falkara.Simulation.MealyMachine.feedback',
    module: 'Coalgebra/MealyMachine',
    title: 'feedback',
    description:
      'The machine that feeds the second part of every output of a Mealy machine back as the second part of its next input, upon the pairs of a state of the machine and the value fed back, so the first value fed back is a part of the state that it starts from.',
    source: 'Falkara',
    kind: 'function',
    references: ['Falkara.Simulation.MealyMachine'],
    design: {
      declaration: 'Falkara.Simulation.MealyMachine.feedback',
      documentation:
        'The machine that feeds the second part of every output of a Mealy machine back as the second part of its next input, upon the pairs of a state of the machine and the value fed back, so the first value fed back is a part of the state that it starts from.',
      derived: [
        {
          role: 'effect',
          documentation:
            'The machine that feeds the second part of every output of a Mealy machine whose every step is an effect back as the second part of its next input, upon the pairs of a state of the machine and the value fed back, so the first value fed back is a part of the state that it starts from.',
        },
      ],
    },
  },
  {
    declaration: 'Falkara.Simulation.MealyMachine.behaviorM',
    module: 'Coalgebra/MealyMachine',
    title: 'behaviorM',
    description:
      'The behavior of a Mealy machine in a monad, which gives from every state upon a stream of inputs the stream in the monad of the outputs that the machine gives upon the inputs one after another.',
    source: 'Falkara',
    kind: 'function',
    references: ['Falkara.Simulation.MealyMachine'],
    design: {
      declaration: 'Falkara.Simulation.MealyMachine.behaviorM',
      documentation:
        'The behavior of a Mealy machine in a monad, which gives from every state upon a stream of inputs the stream in the monad of the outputs that the machine gives upon the inputs one after another.',
      derived: [
        {
          role: 'effect',
          documentation:
            'The behavior of a Mealy machine whose every step is an effect, which gives from every state upon a stream of inputs the stream of the outputs that the machine gives upon the inputs one after another, and fails where a step or the inputs fail.',
        },
      ],
    },
  },
  {
    declaration: 'Falkara.Simulation.MealyMachine.stepsM',
    module: 'Coalgebra/MealyMachine',
    title: 'stepsM',
    description:
      'The steps of a Mealy machine in a monad, which gives from every state upon a stream of inputs the stream in the monad of the steps that the machine takes upon the inputs one after another, each an output with the next state.',
    source: 'Falkara',
    kind: 'function',
    references: ['Falkara.Simulation.MealyMachine'],
    design: {
      declaration: 'Falkara.Simulation.MealyMachine.stepsM',
      documentation:
        'The steps of a Mealy machine in a monad, which gives from every state upon a stream of inputs the stream in the monad of the steps that the machine takes upon the inputs one after another, each an output with the next state.',
      derived: [
        {
          role: 'effect',
          documentation:
            'The steps of a Mealy machine whose every step is an effect, which gives from every state upon a stream of inputs the stream of the steps that the machine takes upon the inputs one after another, each an output with the next state, and fails where a step or the inputs fail.',
        },
      ],
    },
  },
  {
    declaration: 'Falkara.Simulation.MealyMachine.behaviorM_eq_map_stepsM',
    module: 'Coalgebra/MealyMachine',
    title: 'behaviorM_eq_map_stepsM',
    description:
      'In every lawful monad, the behavior of a Mealy machine upon a stream of inputs is the stream of the outputs of its steps.',
    source: 'Falkara',
    kind: 'theorem',
    references: [
      'Falkara.Simulation.MealyMachine.behaviorM',
      'Falkara.Simulation.MealyMachine.stepsM',
    ],
    design: {
      declaration: 'Falkara.Simulation.MealyMachine.behaviorM_eq_map_stepsM',
      documentation:
        'In every lawful monad, the behavior of a Mealy machine upon a stream of inputs is the stream of the outputs of its steps.',
    },
  },
  {
    declaration: 'Falkara.Simulation.MealyMachine.behaviorM_mapOutput',
    module: 'Coalgebra/MealyMachine',
    title: 'behaviorM_mapOutput',
    description:
      'In every lawful monad, the behavior of the machine that maps every output of a Mealy machine maps every output of the behavior of the machine.',
    source: 'Falkara',
    kind: 'theorem',
    references: [
      'Falkara.Simulation.MealyMachine.mapOutput',
      'Falkara.Simulation.MealyMachine.behaviorM',
    ],
    design: {
      declaration: 'Falkara.Simulation.MealyMachine.behaviorM_mapOutput',
      documentation:
        'In every lawful monad, the behavior of the machine that maps every output of a Mealy machine maps every output of the behavior of the machine.',
    },
  },
  {
    declaration: 'Falkara.Simulation.MealyMachine.behaviorM_mapInput',
    module: 'Coalgebra/MealyMachine',
    title: 'behaviorM_mapInput',
    description:
      'In every lawful monad, the behavior of the machine that maps every input of a Mealy machine is the behavior of the machine upon the mapped inputs.',
    source: 'Falkara',
    kind: 'theorem',
    references: [
      'Falkara.Simulation.MealyMachine.mapInput',
      'Falkara.Simulation.MealyMachine.behaviorM',
    ],
    design: {
      declaration: 'Falkara.Simulation.MealyMachine.behaviorM_mapInput',
      documentation:
        'In every lawful monad, the behavior of the machine that maps every input of a Mealy machine is the behavior of the machine upon the mapped inputs.',
    },
  },
  {
    declaration: 'Falkara.Simulation.MealyMachine.behaviorM_ofFunction_series',
    module: 'Coalgebra/MealyMachine',
    title: 'behaviorM_ofFunction_series',
    description:
      'In every lawful monad, the behavior of the machine of a function in series with a Mealy machine is the behavior of the machine that maps every input by the function before the machine takes it.',
    source: 'Falkara',
    kind: 'theorem',
    references: [
      'Falkara.Simulation.MealyMachine.mapInput',
      'Falkara.Simulation.MealyMachine.series',
      'Falkara.Simulation.MealyMachine.ofFunction',
      'Falkara.Simulation.MealyMachine.behaviorM',
    ],
    design: {
      declaration: 'Falkara.Simulation.MealyMachine.behaviorM_ofFunction_series',
      documentation:
        'In every lawful monad, the behavior of the machine of a function in series with a Mealy machine is the behavior of the machine that maps every input by the function before the machine takes it.',
    },
  },
  {
    declaration: 'Falkara.Simulation.MealyMachine.behaviorM_series_ofFunction',
    module: 'Coalgebra/MealyMachine',
    title: 'behaviorM_series_ofFunction',
    description:
      'In every lawful monad, the behavior of a Mealy machine in series with the machine of a function is the behavior of the machine that maps every output of the machine by the function.',
    source: 'Falkara',
    kind: 'theorem',
    references: [
      'Falkara.Simulation.MealyMachine.mapOutput',
      'Falkara.Simulation.MealyMachine.series',
      'Falkara.Simulation.MealyMachine.ofFunction',
      'Falkara.Simulation.MealyMachine.behaviorM',
    ],
    design: {
      declaration: 'Falkara.Simulation.MealyMachine.behaviorM_series_ofFunction',
      documentation:
        'In every lawful monad, the behavior of a Mealy machine in series with the machine of a function is the behavior of the machine that maps every output of the machine by the function.',
    },
  },
  {
    declaration: 'Falkara.Simulation.MealyMachine.behaviorM_identity_series',
    module: 'Coalgebra/MealyMachine',
    title: 'behaviorM_identity_series',
    description:
      'In every lawful monad, the behavior of the identity machine in series with a Mealy machine is the behavior of the machine.',
    source: 'Falkara',
    kind: 'theorem',
    references: [
      'Falkara.Simulation.MealyMachine.series',
      'Falkara.Simulation.MealyMachine.identity',
      'Falkara.Simulation.MealyMachine.behaviorM',
    ],
    design: {
      declaration: 'Falkara.Simulation.MealyMachine.behaviorM_identity_series',
      documentation:
        'In every lawful monad, the behavior of the identity machine in series with a Mealy machine is the behavior of the machine.',
    },
  },
  {
    declaration: 'Falkara.Simulation.MealyMachine.behaviorM_series_identity',
    module: 'Coalgebra/MealyMachine',
    title: 'behaviorM_series_identity',
    description:
      'In every lawful monad, the behavior of a Mealy machine in series with the identity machine is the behavior of the machine.',
    source: 'Falkara',
    kind: 'theorem',
    references: [
      'Falkara.Simulation.MealyMachine.series',
      'Falkara.Simulation.MealyMachine.identity',
      'Falkara.Simulation.MealyMachine.behaviorM',
    ],
    design: {
      declaration: 'Falkara.Simulation.MealyMachine.behaviorM_series_identity',
      documentation:
        'In every lawful monad, the behavior of a Mealy machine in series with the identity machine is the behavior of the machine.',
    },
  },
  {
    declaration: 'Falkara.Simulation.MealyMachine.behaviorM_series_assoc',
    module: 'Coalgebra/MealyMachine',
    title: 'behaviorM_series_assoc',
    description:
      'In every lawful monad, the behavior of three Mealy machines in series is the same whichever two of them compose first.',
    source: 'Falkara',
    kind: 'theorem',
    references: [
      'Falkara.Simulation.MealyMachine.series',
      'Falkara.Simulation.MealyMachine.behaviorM',
    ],
    design: {
      declaration: 'Falkara.Simulation.MealyMachine.behaviorM_series_assoc',
      documentation:
        'In every lawful monad, the behavior of three Mealy machines in series is the same whichever two of them compose first.',
    },
  },
  {
    declaration: 'Falkara.Simulation.MealyMachine.behavior_eq',
    module: 'Coalgebra/MealyMachine',
    title: 'behavior_eq',
    description:
      'The behavior of a Mealy machine at a state upon a stream of inputs opens with the output that the machine gives upon the first input and goes on with the behavior at the next state upon the rest of the inputs.',
    source: 'Falkara',
    kind: 'theorem',
    references: ['Falkara.Simulation.MealyMachine.behavior'],
    design: {
      declaration: 'Falkara.Simulation.MealyMachine.behavior_eq',
      documentation:
        'The behavior of a Mealy machine at a state upon a stream of inputs opens with the output that the machine gives upon the first input and goes on with the behavior at the next state upon the rest of the inputs.',
    },
  },
  {
    declaration: 'Falkara.Simulation.MealyMachine.steps_eq',
    module: 'Coalgebra/MealyMachine',
    title: 'steps_eq',
    description:
      'The steps of a Mealy machine at a state upon a stream of inputs open with the step that the machine takes upon the first input and go on with the steps from the next state upon the rest of the inputs.',
    source: 'Falkara',
    kind: 'theorem',
    references: ['Falkara.Simulation.MealyMachine.steps'],
    design: {
      declaration: 'Falkara.Simulation.MealyMachine.steps_eq',
      documentation:
        'The steps of a Mealy machine at a state upon a stream of inputs open with the step that the machine takes upon the first input and go on with the steps from the next state upon the rest of the inputs.',
    },
  },
  {
    declaration: 'Falkara.Simulation.MealyMachine.behavior_eq_map_steps',
    module: 'Coalgebra/MealyMachine',
    title: 'behavior_eq_map_steps',
    description:
      'The behavior of a Mealy machine at a state upon a stream of inputs is the stream of the outputs of its steps.',
    source: 'Falkara',
    kind: 'theorem',
    references: [
      'Falkara.Simulation.MealyMachine.behavior',
      'Falkara.Simulation.MealyMachine.steps',
    ],
    design: {
      declaration: 'Falkara.Simulation.MealyMachine.behavior_eq_map_steps',
      documentation:
        'The behavior of a Mealy machine at a state upon a stream of inputs is the stream of the outputs of its steps.',
    },
  },
  {
    declaration: 'Falkara.Simulation.MealyMachine.behavior_mapOutput',
    module: 'Coalgebra/MealyMachine',
    title: 'behavior_mapOutput',
    description:
      'The behavior of the machine that maps every output of a Mealy machine maps every output of the behavior of the machine.',
    source: 'Falkara',
    kind: 'theorem',
    references: [
      'Falkara.Simulation.MealyMachine.behavior',
      'Falkara.Simulation.MealyMachine.mapOutput',
    ],
    design: {
      declaration: 'Falkara.Simulation.MealyMachine.behavior_mapOutput',
      documentation:
        'The behavior of the machine that maps every output of a Mealy machine maps every output of the behavior of the machine.',
    },
  },
  {
    declaration: 'Falkara.Simulation.MealyMachine.behavior_mapInput',
    module: 'Coalgebra/MealyMachine',
    title: 'behavior_mapInput',
    description:
      'The behavior of the machine that maps every input before a Mealy machine takes it is the behavior of the machine upon the mapped inputs.',
    source: 'Falkara',
    kind: 'theorem',
    references: [
      'Falkara.Simulation.MealyMachine.behavior',
      'Falkara.Simulation.MealyMachine.mapInput',
    ],
    design: {
      declaration: 'Falkara.Simulation.MealyMachine.behavior_mapInput',
      documentation:
        'The behavior of the machine that maps every input before a Mealy machine takes it is the behavior of the machine upon the mapped inputs.',
    },
  },
  {
    declaration: 'Falkara.Simulation.MealyMachine.behavior_series',
    module: 'Coalgebra/MealyMachine',
    title: 'behavior_series',
    description:
      'The behavior of two Mealy machines in series is the behavior of the second upon the behavior of the first.',
    source: 'Falkara',
    kind: 'theorem',
    references: [
      'Falkara.Simulation.MealyMachine.behavior',
      'Falkara.Simulation.MealyMachine.series',
    ],
    design: {
      declaration: 'Falkara.Simulation.MealyMachine.behavior_series',
      documentation:
        'The behavior of two Mealy machines in series is the behavior of the second upon the behavior of the first.',
    },
  },
  {
    declaration: 'Falkara.Simulation.MealyMachine.behavior_parallel',
    module: 'Coalgebra/MealyMachine',
    title: 'behavior_parallel',
    description:
      'The behavior of two Mealy machines side by side pairs the behavior of the first upon the first parts of the inputs with the behavior of the second upon the second parts.',
    source: 'Falkara',
    kind: 'theorem',
    references: [
      'Falkara.Simulation.MealyMachine.behavior',
      'Falkara.Simulation.MealyMachine.parallel',
    ],
    design: {
      declaration: 'Falkara.Simulation.MealyMachine.behavior_parallel',
      documentation:
        'The behavior of two Mealy machines side by side pairs the behavior of the first upon the first parts of the inputs with the behavior of the second upon the second parts.',
    },
  },
  {
    declaration: 'Falkara.Simulation.MealyMachine.behavior_ofFunction',
    module: 'Coalgebra/MealyMachine',
    title: 'behavior_ofFunction',
    description: 'The behavior of the machine of a function maps every input by the function.',
    source: 'Falkara',
    kind: 'theorem',
    references: [
      'Falkara.Simulation.MealyMachine.behavior',
      'Falkara.Simulation.MealyMachine.ofFunction',
    ],
    design: {
      declaration: 'Falkara.Simulation.MealyMachine.behavior_ofFunction',
      documentation: 'The behavior of the machine of a function maps every input by the function.',
    },
  },
  {
    declaration: 'Falkara.Simulation.MealyMachine.behavior_identity',
    module: 'Coalgebra/MealyMachine',
    title: 'behavior_identity',
    description: 'The behavior of the identity machine gives the inputs as they are.',
    source: 'Falkara',
    kind: 'theorem',
    references: [
      'Falkara.Simulation.MealyMachine.behavior',
      'Falkara.Simulation.MealyMachine.identity',
    ],
    design: {
      declaration: 'Falkara.Simulation.MealyMachine.behavior_identity',
      documentation: 'The behavior of the identity machine gives the inputs as they are.',
    },
  },
  {
    declaration: 'Falkara.Simulation.MealyMachine.behavior_identity_series',
    module: 'Coalgebra/MealyMachine',
    title: 'behavior_identity_series',
    description:
      'The behavior of the identity machine in series with a Mealy machine is the behavior of the machine.',
    source: 'Falkara',
    kind: 'theorem',
    references: [
      'Falkara.Simulation.MealyMachine.behavior',
      'Falkara.Simulation.MealyMachine.series',
      'Falkara.Simulation.MealyMachine.identity',
    ],
    design: {
      declaration: 'Falkara.Simulation.MealyMachine.behavior_identity_series',
      documentation:
        'The behavior of the identity machine in series with a Mealy machine is the behavior of the machine.',
    },
  },
  {
    declaration: 'Falkara.Simulation.MealyMachine.behavior_series_identity',
    module: 'Coalgebra/MealyMachine',
    title: 'behavior_series_identity',
    description:
      'The behavior of a Mealy machine in series with the identity machine is the behavior of the machine.',
    source: 'Falkara',
    kind: 'theorem',
    references: [
      'Falkara.Simulation.MealyMachine.behavior',
      'Falkara.Simulation.MealyMachine.series',
      'Falkara.Simulation.MealyMachine.identity',
    ],
    design: {
      declaration: 'Falkara.Simulation.MealyMachine.behavior_series_identity',
      documentation:
        'The behavior of a Mealy machine in series with the identity machine is the behavior of the machine.',
    },
  },
  {
    declaration: 'Falkara.Simulation.MealyMachine.behavior_ofFunction_series',
    module: 'Coalgebra/MealyMachine',
    title: 'behavior_ofFunction_series',
    description:
      'The behavior of the machine of a function in series with a Mealy machine is the behavior of the machine that maps every input by the function before the machine takes it.',
    source: 'Falkara',
    kind: 'theorem',
    references: [
      'Falkara.Simulation.MealyMachine.behavior',
      'Falkara.Simulation.MealyMachine.mapInput',
      'Falkara.Simulation.MealyMachine.series',
      'Falkara.Simulation.MealyMachine.ofFunction',
    ],
    design: {
      declaration: 'Falkara.Simulation.MealyMachine.behavior_ofFunction_series',
      documentation:
        'The behavior of the machine of a function in series with a Mealy machine is the behavior of the machine that maps every input by the function before the machine takes it.',
    },
  },
  {
    declaration: 'Falkara.Simulation.MealyMachine.behavior_series_ofFunction',
    module: 'Coalgebra/MealyMachine',
    title: 'behavior_series_ofFunction',
    description:
      'The behavior of a Mealy machine in series with the machine of a function is the behavior of the machine that maps every output of the machine by the function.',
    source: 'Falkara',
    kind: 'theorem',
    references: [
      'Falkara.Simulation.MealyMachine.behavior',
      'Falkara.Simulation.MealyMachine.mapOutput',
      'Falkara.Simulation.MealyMachine.series',
      'Falkara.Simulation.MealyMachine.ofFunction',
    ],
    design: {
      declaration: 'Falkara.Simulation.MealyMachine.behavior_series_ofFunction',
      documentation:
        'The behavior of a Mealy machine in series with the machine of a function is the behavior of the machine that maps every output of the machine by the function.',
    },
  },
  {
    declaration: 'Falkara.Simulation.MealyMachine.behavior_series_assoc',
    module: 'Coalgebra/MealyMachine',
    title: 'behavior_series_assoc',
    description:
      'The behavior of three Mealy machines in series is the same whichever two of them compose first.',
    source: 'Falkara',
    kind: 'theorem',
    references: [
      'Falkara.Simulation.MealyMachine.behavior',
      'Falkara.Simulation.MealyMachine.series',
    ],
    design: {
      declaration: 'Falkara.Simulation.MealyMachine.behavior_series_assoc',
      documentation:
        'The behavior of three Mealy machines in series is the same whichever two of them compose first.',
    },
  },
  {
    declaration: 'Falkara.Simulation.ResumptionCoalgebra',
    module: 'Coalgebra/ResumptionCoalgebra',
    title: 'ResumptionCoalgebra',
    description:
      'A resumption coalgebra, which gives from every state either a result or an output and the next state in a monad.',
    source: 'Falkara',
    kind: 'type',
    subkind: 'bundled',
    references: [
      'CategoryTheory.Endofunctor.Coalgebra',
      'CategoryTheory.binaryCoproductFunctor',
      'CategoryTheory.Limits.Types.binaryProductFunctor',
      'Falkara.Simulation.EffectFunctor',
    ],
    design: {
      declaration: 'Falkara.Simulation.ResumptionCoalgebra',
      documentation:
        'A resumption coalgebra, which gives from every state either a result or an output and the next state in a monad.',
      clauses: [{ binder: 'm', name: 'Monad' }],
    },
  },
  {
    declaration: 'Falkara.Simulation.ResumptionCoalgebra.toSequenceCoalgebra',
    module: 'Coalgebra/ResumptionCoalgebra',
    title: 'toSequenceCoalgebra',
    description:
      'The sequence coalgebra that a resumption coalgebra runs as without its result, which gives nothing where the resumption coalgebra gives a result, upon the state space of the coalgebra.',
    source: 'Falkara',
    kind: 'function',
    references: ['Falkara.Simulation.ResumptionCoalgebra', 'Falkara.Simulation.SequenceCoalgebra'],
    design: {
      declaration: 'Falkara.Simulation.ResumptionCoalgebra.toSequenceCoalgebra',
      documentation:
        'The sequence coalgebra that a resumption coalgebra runs as without its result, which gives nothing where the resumption coalgebra gives a result, upon the state space of the coalgebra.',
      derived: [
        {
          role: 'effect',
          documentation:
            'The sequence coalgebra that a resumption coalgebra whose every step is an effect runs as without its result, which gives nothing where the resumption coalgebra gives a result, upon the state space of the coalgebra.',
        },
      ],
    },
  },
  {
    declaration: 'Falkara.Simulation.ResumptionCoalgebra.behavior',
    module: 'Coalgebra/ResumptionCoalgebra',
    title: 'behavior',
    description:
      'The behavior of a resumption coalgebra, which gives from every state the sequence of the outputs that the coalgebra gives from the state on until it gives a result.',
    source: 'Falkara',
    kind: 'function',
    references: ['Falkara.Simulation.ResumptionCoalgebra'],
    design: {
      declaration: 'Falkara.Simulation.ResumptionCoalgebra.behavior',
      documentation:
        'The behavior of a resumption coalgebra, which gives from every state the sequence of the outputs that the coalgebra gives from the state on until it gives a result.',
    },
  },
  {
    declaration: 'Falkara.Simulation.ResumptionCoalgebra.steps',
    module: 'Coalgebra/ResumptionCoalgebra',
    title: 'steps',
    description:
      'The steps of a resumption coalgebra, which gives from every state the sequence of the steps that the coalgebra takes from the state on until it gives a result, each an output with the next state.',
    source: 'Falkara',
    kind: 'function',
    references: ['Falkara.Simulation.ResumptionCoalgebra'],
    design: {
      declaration: 'Falkara.Simulation.ResumptionCoalgebra.steps',
      documentation:
        'The steps of a resumption coalgebra, which gives from every state the sequence of the steps that the coalgebra takes from the state on until it gives a result, each an output with the next state.',
    },
  },
  {
    declaration: 'Falkara.Simulation.ResumptionCoalgebra.behaviorM',
    module: 'Coalgebra/ResumptionCoalgebra',
    title: 'behaviorM',
    description:
      'The behavior of a resumption coalgebra in a monad, which gives from every state the stream in the monad of the outputs that the coalgebra gives from the state on until it gives a result.',
    source: 'Falkara',
    kind: 'function',
    references: ['Falkara.Simulation.ResumptionCoalgebra'],
    design: {
      declaration: 'Falkara.Simulation.ResumptionCoalgebra.behaviorM',
      documentation:
        'The behavior of a resumption coalgebra in a monad, which gives from every state the stream in the monad of the outputs that the coalgebra gives from the state on until it gives a result.',
      derived: [
        {
          role: 'effect',
          documentation:
            'The behavior of a resumption coalgebra whose every step is an effect, which gives from every state the sequence of the outputs that the coalgebra gives from the state on until it gives a result, and fails where a step fails.',
        },
      ],
    },
  },
  {
    declaration: 'Falkara.Simulation.ResumptionCoalgebra.stepsM',
    module: 'Coalgebra/ResumptionCoalgebra',
    title: 'stepsM',
    description:
      'The steps of a resumption coalgebra in a monad, which gives from every state the stream in the monad of the steps that the coalgebra takes from the state on until it gives a result, each an output with the next state.',
    source: 'Falkara',
    kind: 'function',
    references: ['Falkara.Simulation.ResumptionCoalgebra'],
    design: {
      declaration: 'Falkara.Simulation.ResumptionCoalgebra.stepsM',
      documentation:
        'The steps of a resumption coalgebra in a monad, which gives from every state the stream in the monad of the steps that the coalgebra takes from the state on until it gives a result, each an output with the next state.',
      derived: [
        {
          role: 'effect',
          documentation:
            'The steps of a resumption coalgebra whose every step is an effect, which gives from every state the sequence of the steps that the coalgebra takes from the state on until it gives a result, each an output with the next state, and fails where a step fails.',
        },
      ],
    },
  },
  {
    declaration: 'Falkara.Simulation.ResumptionCoalgebra.channel',
    module: 'Coalgebra/ResumptionCoalgebra',
    title: 'channel',
    description:
      'The channel of a resumption coalgebra, which gives from every state the resumption of the outputs that the coalgebra gives from the state on and of the result that it gives at last.',
    source: 'Falkara',
    kind: 'function',
    references: ['Falkara.Simulation.ResumptionCoalgebra'],
    design: {
      declaration: 'Falkara.Simulation.ResumptionCoalgebra.channel',
      documentation:
        'The channel of a resumption coalgebra, which gives from every state the resumption of the outputs that the coalgebra gives from the state on and of the result that it gives at last.',
    },
  },
  {
    declaration: 'Falkara.Simulation.ResumptionCoalgebra.channelM',
    module: 'Coalgebra/ResumptionCoalgebra',
    title: 'channelM',
    description:
      'The channel of a resumption coalgebra in a monad, which gives from every state the resumption in the monad of the outputs that the coalgebra gives from the state on and of the result that it gives at last.',
    source: 'Falkara',
    kind: 'function',
    references: ['Falkara.Simulation.ResumptionCoalgebra'],
    design: {
      declaration: 'Falkara.Simulation.ResumptionCoalgebra.channelM',
      documentation:
        'The channel of a resumption coalgebra in a monad, which gives from every state the resumption in the monad of the outputs that the coalgebra gives from the state on and of the result that it gives at last.',
      derived: [
        {
          role: 'effect',
          documentation:
            'The channel of a resumption coalgebra whose every step is an effect, which emits from every state the outputs that the coalgebra gives from the state on, ends with the result that the coalgebra gives at last, and fails where a step fails.',
        },
      ],
    },
  },
  {
    declaration: 'Falkara.Simulation.ResumptionCoalgebra.channelM_outputs',
    module: 'Coalgebra/ResumptionCoalgebra',
    title: 'channelM_outputs',
    description:
      'In every lawful monad, the outputs of the channel of a resumption coalgebra are its behavior.',
    source: 'Falkara',
    kind: 'theorem',
    references: [
      'Falkara.Simulation.ResumptionCoalgebra.behaviorM',
      'Falkara.Simulation.ResumptionCoalgebra.channelM',
    ],
    design: {
      declaration: 'Falkara.Simulation.ResumptionCoalgebra.channelM_outputs',
      documentation:
        'In every lawful monad, the outputs of the channel of a resumption coalgebra are its behavior.',
    },
  },
  {
    declaration: 'Falkara.Simulation.ResumptionCoalgebra.channel_outputs',
    module: 'Coalgebra/ResumptionCoalgebra',
    title: 'channel_outputs',
    description: 'The outputs of the channel of a resumption coalgebra are its behavior.',
    source: 'Falkara',
    kind: 'theorem',
    references: [
      'Falkara.Simulation.ResumptionCoalgebra.behavior',
      'Falkara.Simulation.ResumptionCoalgebra.channel',
    ],
    design: {
      declaration: 'Falkara.Simulation.ResumptionCoalgebra.channel_outputs',
      documentation: 'The outputs of the channel of a resumption coalgebra are its behavior.',
    },
  },
  {
    declaration: 'Falkara.Simulation.ResumptionCoalgebra.behavior_eq_map_steps',
    module: 'Coalgebra/ResumptionCoalgebra',
    title: 'behavior_eq_map_steps',
    description:
      'The behavior of a resumption coalgebra at a state is the sequence of the outputs of its steps.',
    source: 'Falkara',
    kind: 'theorem',
    references: [
      'Falkara.Simulation.ResumptionCoalgebra.behavior',
      'Falkara.Simulation.ResumptionCoalgebra.steps',
    ],
    design: {
      declaration: 'Falkara.Simulation.ResumptionCoalgebra.behavior_eq_map_steps',
      documentation:
        'The behavior of a resumption coalgebra at a state is the sequence of the outputs of its steps.',
    },
  },
  {
    declaration: 'Falkara.Simulation.SequenceCoalgebra',
    module: 'Coalgebra/SequenceCoalgebra',
    title: 'SequenceCoalgebra',
    description:
      'A sequence coalgebra, which gives from every state either nothing or an output and the next state in a monad.',
    source: 'Falkara',
    kind: 'type',
    subkind: 'bundled',
    references: [
      'CategoryTheory.Endofunctor.Coalgebra',
      'CategoryTheory.Limits.Types.binaryProductFunctor',
      'Falkara.Simulation.EffectFunctor',
    ],
    design: {
      declaration: 'Falkara.Simulation.SequenceCoalgebra',
      documentation:
        'A sequence coalgebra, which gives from every state either nothing or an output and the next state in a monad.',
      clauses: [{ binder: 'm', name: 'Monad' }],
    },
  },
  {
    declaration: 'Falkara.Simulation.SequenceCoalgebra.behavior',
    module: 'Coalgebra/SequenceCoalgebra',
    title: 'behavior',
    description:
      'The behavior of a sequence coalgebra, which gives from every state the sequence of the outputs that the coalgebra gives from the state on until it gives nothing.',
    source: 'Falkara',
    kind: 'function',
    references: ['Falkara.Simulation.SequenceCoalgebra'],
    design: {
      declaration: 'Falkara.Simulation.SequenceCoalgebra.behavior',
      documentation:
        'The behavior of a sequence coalgebra, which gives from every state the sequence of the outputs that the coalgebra gives from the state on until it gives nothing.',
    },
  },
  {
    declaration: 'Falkara.Simulation.SequenceCoalgebra.steps',
    module: 'Coalgebra/SequenceCoalgebra',
    title: 'steps',
    description:
      'The steps of a sequence coalgebra, which gives from every state the sequence of the steps that the coalgebra takes from the state on until it gives nothing, each an output with the next state, the behavior of the coalgebra whose output is the whole step.',
    source: 'Falkara',
    kind: 'function',
    references: ['Falkara.Simulation.SequenceCoalgebra'],
    design: {
      declaration: 'Falkara.Simulation.SequenceCoalgebra.steps',
      documentation:
        'The steps of a sequence coalgebra, which gives from every state the sequence of the steps that the coalgebra takes from the state on until it gives nothing, each an output with the next state, the behavior of the coalgebra whose output is the whole step.',
    },
  },
  {
    declaration: 'Falkara.Simulation.SequenceCoalgebra.mapOutput',
    module: 'Coalgebra/SequenceCoalgebra',
    title: 'mapOutput',
    description:
      'The coalgebra that maps every output of a sequence coalgebra by a function, upon the state space of the coalgebra.',
    source: 'Falkara',
    kind: 'function',
    references: ['Falkara.Simulation.SequenceCoalgebra'],
    design: {
      declaration: 'Falkara.Simulation.SequenceCoalgebra.mapOutput',
      documentation:
        'The coalgebra that maps every output of a sequence coalgebra by a function, upon the state space of the coalgebra.',
      derived: [
        {
          role: 'effect',
          documentation:
            'The coalgebra that maps every output of a sequence coalgebra whose every step is an effect by a function, upon the state space of the coalgebra.',
        },
      ],
    },
  },
  {
    declaration: 'Falkara.Simulation.SequenceCoalgebra.behaviorM',
    module: 'Coalgebra/SequenceCoalgebra',
    title: 'behaviorM',
    description:
      'The behavior of a sequence coalgebra in a monad, which gives from every state the stream in the monad of the outputs that the coalgebra gives from the state on until it gives nothing.',
    source: 'Falkara',
    kind: 'function',
    references: ['Falkara.Simulation.SequenceCoalgebra'],
    design: {
      declaration: 'Falkara.Simulation.SequenceCoalgebra.behaviorM',
      documentation:
        'The behavior of a sequence coalgebra in a monad, which gives from every state the stream in the monad of the outputs that the coalgebra gives from the state on until it gives nothing.',
      derived: [
        {
          role: 'effect',
          documentation:
            'The behavior of a sequence coalgebra whose every step is an effect, which gives from every state the sequence of the outputs that the coalgebra gives from the state on until it gives nothing, and fails where a step fails.',
        },
      ],
    },
  },
  {
    declaration: 'Falkara.Simulation.SequenceCoalgebra.stepsM',
    module: 'Coalgebra/SequenceCoalgebra',
    title: 'stepsM',
    description:
      'The steps of a sequence coalgebra in a monad, which gives from every state the stream in the monad of the steps that the coalgebra takes from the state on until it gives nothing, each an output with the next state.',
    source: 'Falkara',
    kind: 'function',
    references: ['Falkara.Simulation.SequenceCoalgebra'],
    design: {
      declaration: 'Falkara.Simulation.SequenceCoalgebra.stepsM',
      documentation:
        'The steps of a sequence coalgebra in a monad, which gives from every state the stream in the monad of the steps that the coalgebra takes from the state on until it gives nothing, each an output with the next state.',
      derived: [
        {
          role: 'effect',
          documentation:
            'The steps of a sequence coalgebra whose every step is an effect, which gives from every state the sequence of the steps that the coalgebra takes from the state on until it gives nothing, each an output with the next state, and fails where a step fails.',
        },
      ],
    },
  },
  {
    declaration: 'Falkara.Simulation.SequenceCoalgebra.behaviorM_eq_map_stepsM',
    module: 'Coalgebra/SequenceCoalgebra',
    title: 'behaviorM_eq_map_stepsM',
    description:
      'In every lawful monad, the behavior of a sequence coalgebra is the stream of the outputs of its steps.',
    source: 'Falkara',
    kind: 'theorem',
    references: [
      'Falkara.Simulation.SequenceCoalgebra.behaviorM',
      'Falkara.Simulation.SequenceCoalgebra.stepsM',
    ],
    design: {
      declaration: 'Falkara.Simulation.SequenceCoalgebra.behaviorM_eq_map_stepsM',
      documentation:
        'In every lawful monad, the behavior of a sequence coalgebra is the stream of the outputs of its steps.',
    },
  },
  {
    declaration: 'Falkara.Simulation.SequenceCoalgebra.behaviorM_mapOutput',
    module: 'Coalgebra/SequenceCoalgebra',
    title: 'behaviorM_mapOutput',
    description:
      'In every lawful monad, the behavior of the coalgebra that maps every output of a sequence coalgebra maps every output of the behavior of the coalgebra.',
    source: 'Falkara',
    kind: 'theorem',
    references: [
      'Falkara.Simulation.SequenceCoalgebra.mapOutput',
      'Falkara.Simulation.SequenceCoalgebra.behaviorM',
    ],
    design: {
      declaration: 'Falkara.Simulation.SequenceCoalgebra.behaviorM_mapOutput',
      documentation:
        'In every lawful monad, the behavior of the coalgebra that maps every output of a sequence coalgebra maps every output of the behavior of the coalgebra.',
    },
  },
  {
    declaration: 'Falkara.Simulation.SequenceCoalgebra.behavior_eq',
    module: 'Coalgebra/SequenceCoalgebra',
    title: 'behavior_eq',
    description:
      'The behavior of a sequence coalgebra at a state ends where the coalgebra gives nothing, and otherwise opens with the output that the coalgebra gives and goes on with the behavior at the next state.',
    source: 'Falkara',
    kind: 'theorem',
    references: ['Falkara.Simulation.SequenceCoalgebra.behavior'],
    design: {
      declaration: 'Falkara.Simulation.SequenceCoalgebra.behavior_eq',
      documentation:
        'The behavior of a sequence coalgebra at a state ends where the coalgebra gives nothing, and otherwise opens with the output that the coalgebra gives and goes on with the behavior at the next state.',
    },
  },
  {
    declaration: 'Falkara.Simulation.SequenceCoalgebra.steps_eq',
    module: 'Coalgebra/SequenceCoalgebra',
    title: 'steps_eq',
    description:
      'The steps of a sequence coalgebra at a state end where the coalgebra gives nothing, and otherwise open with the step that the coalgebra takes and go on with the steps from the next state.',
    source: 'Falkara',
    kind: 'theorem',
    references: ['Falkara.Simulation.SequenceCoalgebra.steps'],
    design: {
      declaration: 'Falkara.Simulation.SequenceCoalgebra.steps_eq',
      documentation:
        'The steps of a sequence coalgebra at a state end where the coalgebra gives nothing, and otherwise open with the step that the coalgebra takes and go on with the steps from the next state.',
    },
  },
  {
    declaration: 'Falkara.Simulation.SequenceCoalgebra.behavior_eq_map_steps',
    module: 'Coalgebra/SequenceCoalgebra',
    title: 'behavior_eq_map_steps',
    description:
      'The behavior of a sequence coalgebra at a state is the sequence of the outputs of its steps.',
    source: 'Falkara',
    kind: 'theorem',
    references: [
      'Falkara.Simulation.SequenceCoalgebra.behavior',
      'Falkara.Simulation.SequenceCoalgebra.steps',
    ],
    design: {
      declaration: 'Falkara.Simulation.SequenceCoalgebra.behavior_eq_map_steps',
      documentation:
        'The behavior of a sequence coalgebra at a state is the sequence of the outputs of its steps.',
    },
  },
  {
    declaration: 'Falkara.Simulation.SequenceCoalgebra.behavior_mapOutput',
    module: 'Coalgebra/SequenceCoalgebra',
    title: 'behavior_mapOutput',
    description:
      'The behavior of the coalgebra that maps every output of a sequence coalgebra maps every output of the behavior of the coalgebra.',
    source: 'Falkara',
    kind: 'theorem',
    references: [
      'Falkara.Simulation.SequenceCoalgebra.behavior',
      'Falkara.Simulation.SequenceCoalgebra.mapOutput',
    ],
    design: {
      declaration: 'Falkara.Simulation.SequenceCoalgebra.behavior_mapOutput',
      documentation:
        'The behavior of the coalgebra that maps every output of a sequence coalgebra maps every output of the behavior of the coalgebra.',
    },
  },
  {
    declaration: 'Falkara.Simulation.StreamCoalgebra',
    module: 'Coalgebra/StreamCoalgebra',
    title: 'StreamCoalgebra',
    description:
      'A stream coalgebra, which gives from every state an output and the next state in a monad.',
    source: 'Falkara',
    kind: 'type',
    subkind: 'bundled',
    references: [
      'CategoryTheory.Endofunctor.Coalgebra',
      'CategoryTheory.Limits.Types.binaryProductFunctor',
      'Falkara.Simulation.EffectFunctor',
    ],
    design: {
      declaration: 'Falkara.Simulation.StreamCoalgebra',
      documentation:
        'A stream coalgebra, which gives from every state an output and the next state in a monad.',
      clauses: [{ binder: 'm', name: 'Monad' }],
    },
  },
  {
    declaration: 'Falkara.Simulation.StreamCoalgebra.behavior',
    module: 'Coalgebra/StreamCoalgebra',
    title: 'behavior',
    description:
      'The behavior of a stream coalgebra, which gives from every state the stream of the outputs that the coalgebra gives from the state on.',
    source: 'Falkara',
    kind: 'function',
    references: ['Falkara.Simulation.StreamCoalgebra'],
    design: {
      declaration: 'Falkara.Simulation.StreamCoalgebra.behavior',
      documentation:
        'The behavior of a stream coalgebra, which gives from every state the stream of the outputs that the coalgebra gives from the state on.',
    },
  },
  {
    declaration: 'Falkara.Simulation.StreamCoalgebra.steps',
    module: 'Coalgebra/StreamCoalgebra',
    title: 'steps',
    description:
      'The steps of a stream coalgebra, which gives from every state the stream of the steps that the coalgebra takes from the state on, each an output with the next state, the behavior of the coalgebra whose output is the whole step.',
    source: 'Falkara',
    kind: 'function',
    references: ['Falkara.Simulation.StreamCoalgebra'],
    design: {
      declaration: 'Falkara.Simulation.StreamCoalgebra.steps',
      documentation:
        'The steps of a stream coalgebra, which gives from every state the stream of the steps that the coalgebra takes from the state on, each an output with the next state, the behavior of the coalgebra whose output is the whole step.',
    },
  },
  {
    declaration: 'Falkara.Simulation.StreamCoalgebra.mapOutput',
    module: 'Coalgebra/StreamCoalgebra',
    title: 'mapOutput',
    description:
      'The coalgebra that maps every output of a stream coalgebra by a function, upon the state space of the coalgebra.',
    source: 'Falkara',
    kind: 'function',
    references: ['Falkara.Simulation.StreamCoalgebra'],
    design: {
      declaration: 'Falkara.Simulation.StreamCoalgebra.mapOutput',
      documentation:
        'The coalgebra that maps every output of a stream coalgebra by a function, upon the state space of the coalgebra.',
      derived: [
        {
          role: 'effect',
          documentation:
            'The coalgebra that maps every output of a stream coalgebra whose every step is an effect by a function, upon the state space of the coalgebra.',
        },
      ],
    },
  },
  {
    declaration: 'Falkara.Simulation.StreamCoalgebra.toMealyMachine',
    module: 'Coalgebra/StreamCoalgebra',
    title: 'toMealyMachine',
    description:
      'The Mealy machine that a stream coalgebra runs as, which takes inputs that carry nothing and gives upon every one of them the step of the coalgebra, upon the state space of the coalgebra.',
    source: 'Falkara',
    kind: 'function',
    references: ['Falkara.Simulation.MealyMachine', 'Falkara.Simulation.StreamCoalgebra'],
    design: {
      declaration: 'Falkara.Simulation.StreamCoalgebra.toMealyMachine',
      documentation:
        'The Mealy machine that a stream coalgebra runs as, which takes inputs that carry nothing and gives upon every one of them the step of the coalgebra, upon the state space of the coalgebra.',
      clauses: [{ binder: 'm', name: 'Monad' }],
    },
  },
  {
    declaration: 'Falkara.Simulation.StreamCoalgebra.behaviorM',
    module: 'Coalgebra/StreamCoalgebra',
    title: 'behaviorM',
    description:
      'The behavior of a stream coalgebra in a monad, which gives from every state the stream in the monad of the outputs that the coalgebra gives from the state on.',
    source: 'Falkara',
    kind: 'function',
    references: ['Falkara.Simulation.StreamCoalgebra'],
    design: {
      declaration: 'Falkara.Simulation.StreamCoalgebra.behaviorM',
      documentation:
        'The behavior of a stream coalgebra in a monad, which gives from every state the stream in the monad of the outputs that the coalgebra gives from the state on.',
      derived: [
        {
          role: 'effect',
          documentation:
            'The behavior of a stream coalgebra whose every step is an effect, which gives from every state the stream of the outputs that the coalgebra gives from the state on, and fails where a step fails.',
        },
      ],
    },
  },
  {
    declaration: 'Falkara.Simulation.StreamCoalgebra.stepsM',
    module: 'Coalgebra/StreamCoalgebra',
    title: 'stepsM',
    description:
      'The steps of a stream coalgebra in a monad, which gives from every state the stream in the monad of the steps that the coalgebra takes from the state on, each an output with the next state.',
    source: 'Falkara',
    kind: 'function',
    references: ['Falkara.Simulation.StreamCoalgebra'],
    design: {
      declaration: 'Falkara.Simulation.StreamCoalgebra.stepsM',
      documentation:
        'The steps of a stream coalgebra in a monad, which gives from every state the stream in the monad of the steps that the coalgebra takes from the state on, each an output with the next state.',
      derived: [
        {
          role: 'effect',
          documentation:
            'The steps of a stream coalgebra whose every step is an effect, which gives from every state the stream of the steps that the coalgebra takes from the state on, each an output with the next state, and fails where a step fails.',
        },
      ],
    },
  },
  {
    declaration: 'Falkara.Simulation.StreamCoalgebra.behaviorM_eq_map_stepsM',
    module: 'Coalgebra/StreamCoalgebra',
    title: 'behaviorM_eq_map_stepsM',
    description:
      'In every lawful monad, the behavior of a stream coalgebra is the stream of the outputs of its steps.',
    source: 'Falkara',
    kind: 'theorem',
    references: [
      'Falkara.Simulation.StreamCoalgebra.behaviorM',
      'Falkara.Simulation.StreamCoalgebra.stepsM',
    ],
    design: {
      declaration: 'Falkara.Simulation.StreamCoalgebra.behaviorM_eq_map_stepsM',
      documentation:
        'In every lawful monad, the behavior of a stream coalgebra is the stream of the outputs of its steps.',
    },
  },
  {
    declaration: 'Falkara.Simulation.StreamCoalgebra.behaviorM_mapOutput',
    module: 'Coalgebra/StreamCoalgebra',
    title: 'behaviorM_mapOutput',
    description:
      'In every lawful monad, the behavior of the coalgebra that maps every output of a stream coalgebra maps every output of the behavior of the coalgebra.',
    source: 'Falkara',
    kind: 'theorem',
    references: [
      'Falkara.Simulation.StreamCoalgebra.mapOutput',
      'Falkara.Simulation.StreamCoalgebra.behaviorM',
    ],
    design: {
      declaration: 'Falkara.Simulation.StreamCoalgebra.behaviorM_mapOutput',
      documentation:
        'In every lawful monad, the behavior of the coalgebra that maps every output of a stream coalgebra maps every output of the behavior of the coalgebra.',
    },
  },
  {
    declaration: 'Falkara.Simulation.StreamCoalgebra.behaviorM_toMealyMachine',
    module: 'Coalgebra/StreamCoalgebra',
    title: 'behaviorM_toMealyMachine',
    description:
      'In every lawful monad, the Mealy machine of a stream coalgebra behaves upon any inputs as the coalgebra.',
    source: 'Falkara',
    kind: 'theorem',
    references: [
      'Falkara.Simulation.MealyMachine.behaviorM',
      'Falkara.Simulation.StreamCoalgebra.toMealyMachine',
      'Falkara.Simulation.StreamCoalgebra.behaviorM',
    ],
    design: {
      declaration: 'Falkara.Simulation.StreamCoalgebra.behaviorM_toMealyMachine',
      documentation:
        'In every lawful monad, the Mealy machine of a stream coalgebra behaves upon any inputs as the coalgebra.',
    },
  },
  {
    declaration: 'Falkara.Simulation.StreamCoalgebra.behavior_eq',
    module: 'Coalgebra/StreamCoalgebra',
    title: 'behavior_eq',
    description:
      'The behavior of a stream coalgebra at a state opens with the output that the coalgebra gives from the state and goes on with the behavior at the next state.',
    source: 'Falkara',
    kind: 'theorem',
    references: ['Falkara.Simulation.StreamCoalgebra.behavior'],
    design: {
      declaration: 'Falkara.Simulation.StreamCoalgebra.behavior_eq',
      documentation:
        'The behavior of a stream coalgebra at a state opens with the output that the coalgebra gives from the state and goes on with the behavior at the next state.',
    },
  },
  {
    declaration: 'Falkara.Simulation.StreamCoalgebra.steps_eq',
    module: 'Coalgebra/StreamCoalgebra',
    title: 'steps_eq',
    description:
      'The steps of a stream coalgebra at a state open with the step that the coalgebra takes from the state and go on with the steps from the next state.',
    source: 'Falkara',
    kind: 'theorem',
    references: ['Falkara.Simulation.StreamCoalgebra.steps'],
    design: {
      declaration: 'Falkara.Simulation.StreamCoalgebra.steps_eq',
      documentation:
        'The steps of a stream coalgebra at a state open with the step that the coalgebra takes from the state and go on with the steps from the next state.',
    },
  },
  {
    declaration: 'Falkara.Simulation.StreamCoalgebra.behavior_eq_map_steps',
    module: 'Coalgebra/StreamCoalgebra',
    title: 'behavior_eq_map_steps',
    description:
      'The behavior of a stream coalgebra at a state is the stream of the outputs of its steps.',
    source: 'Falkara',
    kind: 'theorem',
    references: [
      'Falkara.Simulation.StreamCoalgebra.behavior',
      'Falkara.Simulation.StreamCoalgebra.steps',
    ],
    design: {
      declaration: 'Falkara.Simulation.StreamCoalgebra.behavior_eq_map_steps',
      documentation:
        'The behavior of a stream coalgebra at a state is the stream of the outputs of its steps.',
    },
  },
  {
    declaration: 'Falkara.Simulation.StreamCoalgebra.behavior_mapOutput',
    module: 'Coalgebra/StreamCoalgebra',
    title: 'behavior_mapOutput',
    description:
      'The behavior of the coalgebra that maps every output of a stream coalgebra maps every output of the behavior of the coalgebra.',
    source: 'Falkara',
    kind: 'theorem',
    references: [
      'Falkara.Simulation.StreamCoalgebra.behavior',
      'Falkara.Simulation.StreamCoalgebra.mapOutput',
    ],
    design: {
      declaration: 'Falkara.Simulation.StreamCoalgebra.behavior_mapOutput',
      documentation:
        'The behavior of the coalgebra that maps every output of a stream coalgebra maps every output of the behavior of the coalgebra.',
    },
  },
  {
    declaration: 'Falkara.Simulation.StreamCoalgebra.behavior_toMealyMachine',
    module: 'Coalgebra/StreamCoalgebra',
    title: 'behavior_toMealyMachine',
    description:
      'The Mealy machine of a stream coalgebra behaves upon any inputs as the coalgebra.',
    source: 'Falkara',
    kind: 'theorem',
    references: [
      'Falkara.Simulation.MealyMachine.behavior',
      'Falkara.Simulation.StreamCoalgebra.behavior',
      'Falkara.Simulation.StreamCoalgebra.toMealyMachine',
    ],
    design: {
      declaration: 'Falkara.Simulation.StreamCoalgebra.behavior_toMealyMachine',
      documentation:
        'The Mealy machine of a stream coalgebra behaves upon any inputs as the coalgebra.',
    },
  },
  {
    declaration: 'CategoryTheory.Functor',
    module: 'Functor',
    catalog: 'Category',
    title: 'Functor',
    description:
      'A functor, which maps objects and morphisms and preserves identity morphisms and composition.',
    mathlib:
      '`Functor C D` represents a functor between categories `C` and `D`.\n\nTo apply a functor `F` to an object use `F.obj X`, and to a morphism use `F.map f`.\n\nThe axiom `map_id` expresses preservation of identities, and\n`map_comp` expresses functoriality.\n',
    source: 'Mathlib',
    kind: 'type',
    subkind: 'functorClass',
    references: [],
    design: {
      declaration: 'CategoryTheory.Functor',
      documentation:
        'A functor, which maps objects and morphisms and preserves identity morphisms and composition.',
      clauses: [
        {
          binder: 'obj',
          name: 'Endofunctor',
          documentation: 'The action of a functor on objects.',
        },
        { binder: 'map', documentation: 'The action of a functor on morphisms.' },
        { binder: 'map_id', documentation: 'A functor preserves identity morphisms.' },
        { binder: 'map_comp', documentation: 'A functor preserves composition.' },
      ],
    },
  },
  {
    declaration: 'CategoryTheory.Functor.id',
    module: 'Functor',
    owner: 'CategoryTheory.Functor',
    title: 'id',
    description: 'An identity functor, which maps every type to itself.',
    mathlib: '`𝟭 C` is the identity functor on a category `C`. ',
    source: 'Mathlib',
    kind: 'function',
    references: ['CategoryTheory.Functor'],
    design: {
      declaration: 'CategoryTheory.Functor.id',
      documentation: 'An identity functor, which maps every type to itself.',
    },
  },
  {
    declaration: 'CategoryTheory.Functor.comp',
    module: 'Functor',
    owner: 'CategoryTheory.Functor',
    title: 'comp',
    description:
      'A composite of two endofunctors, which applies the first endofunctor and then the second endofunctor.',
    mathlib:
      '`F ⋙ G` is the composition of a functor `F` and a functor `G` \\(`F` first, then `G`\\).\n',
    source: 'Mathlib',
    kind: 'function',
    references: ['CategoryTheory.Functor'],
    design: {
      declaration: 'CategoryTheory.Functor.comp',
      documentation:
        'A composite of two endofunctors, which applies the first endofunctor and then the second endofunctor.',
      clauses: [
        { binder: 'F', name: 'FirstEndofunctor' },
        { binder: 'G', name: 'SecondEndofunctor' },
      ],
    },
  },
  {
    declaration: 'CategoryTheory.Functor.const',
    module: 'Functor',
    owner: 'CategoryTheory.Functor',
    title: 'const',
    description: 'A constant functor, which maps every type to the constant.',
    mathlib:
      'The functor sending `X : C` to the constant functor `J ⥤ C` sending everything to `X`.',
    source: 'Mathlib',
    kind: 'function',
    references: ['CategoryTheory.Functor'],
    design: {
      declaration: 'CategoryTheory.Functor.const',
      documentation: 'A constant functor, which maps every type to the constant.',
      clauses: [{ binder: 'X', name: 'Constant' }],
    },
  },
  {
    declaration: 'CategoryTheory.binaryCoproductFunctor',
    module: 'Functor/BinaryCoproductFunctor',
    title: 'binaryCoproductFunctor',
    description:
      'A functor of binary coproducts, which maps every type to its binary coproduct with the summand.',
    source: 'Falkara',
    kind: 'function',
    references: ['CategoryTheory.Functor'],
    design: {
      declaration: 'CategoryTheory.binaryCoproductFunctor',
      documentation:
        'A functor of binary coproducts, which maps every type to its binary coproduct with the summand.',
      derived: [
        {
          role: 'instance',
          documentation:
            'Gives the instance of a functor of binary coproducts, which maps the value of a success.',
        },
      ],
    },
  },
  {
    declaration: 'CategoryTheory.Limits.Types.binaryProductFunctor',
    module: 'Functor/BinaryProductFunctor',
    title: 'binaryProductFunctor',
    description:
      'A functor of binary products, which maps every type to its binary product with the factor.',
    mathlib: 'The functor which sends `X, Y` to the product type `X × Y`. ',
    source: 'Mathlib',
    kind: 'function',
    references: ['CategoryTheory.Functor'],
    design: {
      declaration: 'CategoryTheory.Limits.Types.binaryProductFunctor',
      documentation:
        'A functor of binary products, which maps every type to its binary product with the factor.',
      clauses: [
        { binder: 'X', name: 'Factor' },
        {
          binder: 'Prod',
          name: 'Product',
          documentation:
            'A binary product of an output and the next state, which a coalgebra of the functor gives from every state.',
        },
        {
          binder: 'fst',
          name: 'output',
          documentation: 'The output that the coalgebra gives from the state.',
        },
        { binder: 'snd', name: 'next', documentation: 'The state that follows the state.' },
      ],
      derived: [
        {
          role: 'instance',
          documentation:
            'Gives the instance of a functor of binary products, which maps the next state of a product.',
        },
      ],
    },
  },
  {
    declaration: 'Falkara.Simulation.EffectFunctor',
    module: 'Functor/EffectFunctor',
    title: 'EffectFunctor',
    description:
      'An effect functor, which maps every type to the effects that need the requirements and either fail with the failure or succeed with a value of the type.',
    source: 'Falkara',
    kind: 'type',
    subkind: 'typeConstructor',
    references: ['CategoryTheory.Functor'],
    design: {
      declaration: 'Falkara.Simulation.EffectFunctor',
      documentation:
        'An effect functor, which maps every type to the effects that need the requirements and either fail with the failure or succeed with a value of the type.',
      derived: [
        {
          role: 'instance',
          documentation:
            'Gives the instance of an effect functor, which maps the value that an effect succeeds with.',
        },
      ],
    },
  },
  {
    declaration: 'CategoryTheory.coyoneda',
    module: 'Functor/ExponentFunctor',
    title: 'exponentFunctor',
    description:
      'An exponent functor, which maps every type to the functions from the exponent into the type.',
    mathlib: 'The co-Yoneda embedding, as a functor from `Cᵒᵖ` into co-presheaves on `C`.\n',
    source: 'Mathlib',
    kind: 'function',
    references: ['CategoryTheory.Functor'],
    design: {
      declaration: 'CategoryTheory.coyoneda',
      name: 'exponentFunctor',
      documentation:
        'An exponent functor, which maps every type to the functions from the exponent into the type.',
      clauses: [{ binder: 'k', name: 'Exponent' }],
      derived: [
        {
          role: 'instance',
          documentation:
            'Gives the instance of an exponent functor, which maps the result of a function.',
        },
      ],
    },
  },
];

/** The identity of the image of the checker that the primitives go with, which the checker gives on `/design/capabilities`. */
export const image = '1f238841b380c6a0';
