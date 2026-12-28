# 11: Register the Renovate GitHub App

**What to build:** A GitHub App owned by the maintainer's account exists, installed only on `cc_kitt`, that Renovate on librem can authenticate as (ADR-0006). Its pull requests then appear as the App's bot and trigger CI.

**Blocked by:** None (can start immediately).

**Status:** ready-for-human

- [ ] The App is registered under the maintainer's personal account, with "Only on this account" selected.
- [ ] It has the repository permissions Renovate's GitHub platform docs list for self-hosted use.
- [ ] It's installed on `cc_kitt` only.
- [ ] The App ID, the installation ID and the private key are recorded, with the key added to sops in `infra`. No secret goes into this repo.
