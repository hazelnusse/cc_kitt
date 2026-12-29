# 11: Register the Renovate GitHub App

**What to build:** A GitHub App owned by the maintainer's account exists, installed only on `cc_kitt`, that Renovate on librem can authenticate as (ADR-0006). Its pull requests then appear as the App's bot and trigger CI.

**Blocked by:** None (can start immediately).

**Status:** resolved

- [x] The App is registered under the maintainer's personal account, with "Only on this account" selected.
- [x] It has the repository permissions Renovate's GitHub platform docs list for self-hosted use.
- [x] It's installed on `cc_kitt` only.
- [x] The App ID, the installation ID and the private key are recorded, with the key added to sops in `infra`. No secret goes into this repo.
  - The key is `renovate-github-app-key` in `infra`'s `secrets/librem.yaml`, on the `renovate` branch, to be committed with ticket 12. Checked on 2026-12-29: an installation token minted from it reaches only `hazelnusse/cc_kitt`.

## Steps

The IDs below aren't secret; write them into this file. Only the private key is secret.

1. **Register the App** at <https://github.com/settings/apps/new>:
   - **GitHub App name:** something globally unique, such as `hazelnusse-renovate`. Its slug (the name lowercased, with spaces replaced by hyphens) becomes the bot's login, `<slug>[bot]`.
   - **Homepage URL:** `https://github.com/hazelnusse/cc_kitt`.
   - **Callback URL:** leave empty. Leave "Request user authorization (OAuth) during installation" unchecked.
   - **Webhook:** uncheck **Active**. Renovate runs on a timer and doesn't need events.
   - **Repository permissions:**

     | Permission | Access |
     |---|---|
     | Administration | Read-only |
     | Checks | Read and write |
     | Commit statuses | Read and write |
     | Contents | Read and write |
     | Dependabot alerts | Read-only (optional: lets Renovate see vulnerability alerts) |
     | Issues | Read and write (the Dependency Dashboard issue) |
     | Metadata | Read-only (always on) |
     | Pull requests | Read and write |
     | Workflows | Read and write (needed to bump actions in `.github/workflows`) |

     Leave the rest at **No access**. That includes Merge queues, which cc_kitt doesn't use.
   - **Organization and account permissions:** none.
   - **Where can this GitHub App be installed?** Select **Only on this account**.
   - Click **Create GitHub App**.
2. **Record the App ID.** It's shown at the top of the App's settings page, next to the Client ID. Write the App ID here.
3. **Generate the private key.** At the bottom of the same page, click **Generate a private key**. The browser downloads a `.pem` file. GitHub keeps only the public half, so if the key is lost, generate a new one and delete the old one.
4. **Put the key in sops**, in the `infra` repo, from `~/repos/infra`. Renovate runs on librem, so the key goes in `secrets/librem.yaml`:
   ```
   sops secrets/librem.yaml
   ```
   Add the key as a block scalar, with every line of the `.pem` indented two spaces:
   ```yaml
   renovate-github-app-key: |
     -----BEGIN RSA PRIVATE KEY-----
     ...
     -----END RSA PRIVATE KEY-----
   ```
   Save, then check that it decrypts to the same file and delete the download:
   ```
   diff <(sops -d --extract '["renovate-github-app-key"]' secrets/librem.yaml) ~/Downloads/<name>.pem && shred -u ~/Downloads/<name>.pem
   ```
   Leave the encrypted change uncommitted for ticket 12, or commit it on its own branch in `infra`. Ticket 12 declares the secret in Nix.
5. **Install the App.** On the App's settings page, open **Install App**, then **Install** next to your account. Choose **Only select repositories**, pick `cc_kitt`, and click **Install**.
6. **Record the installation ID.** After installing, the browser is at `https://github.com/settings/installations/<installation-id>`. Write that number here.
7. **Record the bot's user ID.** Ticket 12 needs it for Renovate's commit author, `<slug>[bot] <<id>+<slug>[bot]@users.noreply.github.com>`:
   ```
   gh api '/users/<slug>[bot]' --jq .id
   ```

Recorded values:

- App name and slug: hazelnusse-renovate
- App ID: 6452531
- Installation ID: 199072648
- Bot user ID: 375244796
