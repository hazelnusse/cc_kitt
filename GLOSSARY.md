# cpp_template

Shared C++ tooling and infrastructure (toolchains, build configuration, a test framework), kept in one place so that **Downstream projects** reuse it instead of each keeping their own.

## Language

**Downstream project**:
A C++ project that reuses this repo's tooling and infrastructure rather than holding its own version of it.
_Avoid_: consumer, template copy

**Implicit dependency**:
A tool that Bazel or a rule set assumes is installed on the system, instead of declaring it as a dependency, so it can only be found on PATH.
_Avoid_: system dependency, host tool
