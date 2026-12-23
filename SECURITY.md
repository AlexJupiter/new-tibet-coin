# Reporting a security issue

For a suspected vulnerability in New Tibet Coin, its deployment tools or the Foundation transaction guides, email [hello@newtibet.com](mailto:hello@newtibet.com) with the subject **Private security report – New Tibet Coin**. This is the [New Tibet Foundation’s general contact](https://newtibet.com/). Ask for the technical team and a private channel for sensitive details.

In your first message, include the affected network, public contract address or repository revision, a brief description of the impact and a way to reach you. Once you have a private channel, include a minimal reproduction using a local test environment, expected and actual results, and relevant public transaction hashes.

- Keep sensitive details out of public issues, pull requests and social media while the team investigates.
- Never send seed phrases, private keys, API credentials, signed transactions or sensitive user data.
- Use disposable test accounts and local simulations. Do not move other people’s funds or disrupt the live deployment.

## Scope and response

The [deployed Ethereum contract](https://etherscan.io/address/0x632aB1c29DBc91fec76AC87854f3B3F59da13e21#code) is immutable. The Foundation cannot install a patch at this address, reverse transactions or pause general transfers after they open. Reports can inform operational safeguards, user guidance and changes to repository tools.

For the exact build, review the [deployment record](docs/HISTORY.md#rc25-deployments), [Foundation powers](README.md#foundation-powers) and [audit history](README.md#audit-status).
