# RustXNG

Flux deploys [RustXNG](../../../kubernetes/apps/rustxng/) at
`http://rustxng.rustxng.svc.cluster.local`. Only the search service has a
ClusterIP. Search queries go to the standard RustXNG sources. FastEmbed runs
on CPU in the same Pod and listens on loopback.

## Check the deployment

```bash
kubectl -n rustxng rollout status deployment/rustxng
kubectl -n rustxng port-forward service/rustxng 29483:80
```

Open [the search page](http://127.0.0.1:29483/) or run this check in another
terminal. It selects two built-in sources so it works without live search
providers. Selecting just one source bypasses embedding re-ranking.

```bash
curl -fsSG http://127.0.0.1:29483/search \
  --data-urlencode 'q=serde rust crate serialization' \
  --data-urlencode 'engines=doc catalog,resolver' \
  -d strict_engines=1 -d language=en -d format=json -d explain=1 |
  jq -e '[.results[] | {title, embedding: .score_breakdown.embedding}] | select(any(.embedding > 0))'
```

## Find a repository or package

Enter `!gh !crates !npm ripgrep` in the search box to search GitHub,
crates.io and npm together. If you know the registry, use a single shortcut
such as `!crates serde`.

For API requests, use `strategy=staged` when a slower source matters. With
these three engines, RustXNG starts them together and waits for each to
finish or time out. This can take longer than the default parallel search,
which can stop early once it has enough results.

```bash
curl -fsSG http://127.0.0.1:29483/search \
  --data-urlencode 'q=ripgrep' \
  --data-urlencode 'engines=github,crates.io,npm' \
  -d strict_engines=1 -d strategy=staged -d language=en -d format=json |
  jq '{urls: [.results[:5][].url], errors: .unresponsive_engines}'
```

## Change the ranking

Edit [settings.toml](../../../kubernetes/apps/rustxng/settings.toml).
Kustomize includes a content hash in the ConfigMap name, so changes roll the
Pod. RustXNG sends the query and up to `embedding_topk` title and snippet pairs
in one request. `embedding_weight` scales the cosine similarity added to
each score. Only those top results can change places during this step.
If the search deadline expires, the existing ranking stands.
Set `embedding_topk = 0` to skip inference and compare the original ranking.

The [adapter](../../../nix/packages/rustxng-fastembed.py) applies the E5
`query: ` prefix to the first input and `passage: ` to the others. This assumes
the Web search request format. Document-only indexing requires different input
handling.

## Build and release

Nix reads `embedding_model` from the search settings and bundles the
[pinned model and tokenizer](../../../nix/packages/multilingual-e5-small.nix)
in the image. The sidecar runs on a read-only filesystem. It uses the CPU
provider from the standard nixpkgs build of ONNX Runtime so CI can reuse
cached binaries.

```bash
nix build --no-link .#checks.x86_64-linux.rustxng-fastembed-image
nix build .#rustxng-fastembed-image
```

After CI passes on the default branch, the [release workflow](../../../.github/workflows/release.yaml)
publishes `ghcr.io/cons-tan-tan/rustxng-fastembed:main`. On first publication,
verify that cluster nodes can pull the package without credentials. Flux can
reconcile before publication, in which case the kubelet retries the pull.
Renovate proposes updates to the pinned sidecar digest for review. Update the
RustXNG version and digest together in the [Deployment](../../../kubernetes/apps/rustxng/deployment.yaml)
and repeat the two-source check after an upgrade.
