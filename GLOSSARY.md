# cc_kitt

Shared C++ tooling and infrastructure (toolchains, build configuration, a test framework), kept in one place so that **Downstream projects** reuse it instead of each keeping their own.

## Language

**Downstream project**:
A C++ project that reuses this repo's tooling and infrastructure rather than holding its own version of it, and inherits its development dependencies.
_Avoid_: consumer, template copy

**Library consumer**:
A project that depends on the library code a **Downstream project** ships, and on none of its tooling or this repo's.
_Avoid_: consumer (unqualified), end user

**Workspace file**:
A file a **Downstream project** must keep in its own repository, because it's read before any dependency is fetched, so this repo generates it and checks that the downstream copy hasn't drifted.
_Avoid_: stub, template file, vendored copy

**Implicit dependency**:
A tool that Bazel or a rule set assumes is installed on the system, instead of declaring it as a dependency, so it can only be found on PATH.
_Avoid_: system dependency, host tool
