# docker-mcp-git (AUR)

This is my packaging for [`docker-mcp-git`](https://aur.archlinux.org/packages/docker-mcp-git),
the [Docker MCP Gateway](https://github.com/docker/mcp-gateway) CLI plugin, built from the
latest upstream source.

It's a `-git` package, so `makepkg` runs `pkgver()` on your machine when you install it and
builds whatever is on upstream `main` at that moment. That way it never goes stale and I
don't have to bump the version by hand.

## How it stays current

If you use `paru` or `yay` with `--devel`, you get every upstream change on your own and I
don't have to lift a finger. If you don't use `--devel`, you'll see an update whenever my CI
refreshes the version on the AUR.

The [Publish to AUR](.github/workflows/publish-aur.yml) workflow runs once a day, and also
when I trigger it. It figures out the version from upstream, rebuilds `.SRCINFO`, and pushes
to the AUR only when the version really changed. It never builds the package itself, that
part runs on your machine.

## Building it yourself

```sh
makepkg -si
```

If I change the PKGBUILD in a way that touches more than the version, I rebuild the
`.SRCINFO` before I commit:

```sh
makepkg --printsrcinfo > .SRCINFO
```
