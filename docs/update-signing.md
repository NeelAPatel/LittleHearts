# Windows update signing

1. Outside the repository, run `dotnet run windows/update-trial/sign-update.cs -- keygen <private-key-path>` and save the printed public key in `windows/update-public-key.txt`. Commit only that public key.
2. Put the private key contents in the `LITTLEHEARTS_UPDATE_KEY` secret in the GitHub `release` environment. Limit that environment to `main`.
3. Keep a backup of the private key in a password manager.

If the private key is lost, existing installations cannot verify updates signed with a replacement. Ship a new installer with a new public key and ask users to install it manually; then future updates can use the new key.
