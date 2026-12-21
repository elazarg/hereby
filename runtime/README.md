# Portable Hereby evaluation

These two JavaScript modules belong to Hereby's formats. Both work in plain Node and as browser scripts. They have no DOM, Lean or reader dependencies.

- [circuit.js](circuit.js) runs a saved finite program, investigates partially settled inputs and compares aligned readings. [Snapshot replay](../checks/snapshot.cjs) uses the interpreter to check an exported report. The offline reader packages the same code.
- [answer.js](answer.js) consumes an already projected answer and checks settings for its free parameters. [Source replay](../checks/replay-cases.cjs) compares it with the result computed from the saved program.

Use the runtime matching the program format. The reader and replay checker share the circuit interpreter. Agreement between them alone cannot establish that the interpreter is correct. [The exploration checks](../views/check-explore.cjs) compare it with Lean. The links under `views/` preserve the earlier asset paths.

Run `node checks/test-snapshot.cjs` after building `law` to exercise the program, report and answer formats without loading any reader code.
