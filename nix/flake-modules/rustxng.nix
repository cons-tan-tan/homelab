{ lib, ... }:
{
  perSystem =
    { pkgs, system, ... }:
    let
      app = ../../kubernetes/apps/rustxng;
      settings = (builtins.fromTOML (builtins.readFile (app + "/settings.toml"))).search;
      model = pkgs.callPackage ../packages/multilingual-e5-small.nix {
        modelName = settings.embedding_model;
      };
      server = pkgs.writers.writePython3Bin "rustxng-fastembed" {
        libraries = [ pkgs.python3Packages.fastembed ];
      } ../packages/rustxng-fastembed.py;
      environment = [
        "MODEL_NAME=${settings.embedding_model}"
        "MODEL_DIR=${model}"
        "HF_HUB_OFFLINE=1"
        "TOKENIZERS_PARALLELISM=false"
        "OPENBLAS_NUM_THREADS=1"
      ];
      image = pkgs.dockerTools.buildLayeredImage {
        name = "rustxng-fastembed";
        tag = "main";
        contents = [ server ];
        config = {
          Entrypoint = [ "/bin/rustxng-fastembed" ];
          User = "10001:10001";
          Env = environment;
          Labels."org.opencontainers.image.source" = "https://github.com/cons-tan-tan/homelab";
        };
      };
    in
    lib.optionalAttrs (system == "x86_64-linux") {
      packages.rustxng-fastembed-image = image;
      checks.rustxng-fastembed-image =
        pkgs.runCommand "rustxng-fastembed-test"
          {
            nativeBuildInputs = [
              server
              pkgs.curl
              pkgs.jq
              pkgs.kustomize
            ];
          }
          ''
            set -euo pipefail
            test -s ${image}
            kustomize build ${app} > /dev/null
            export ${lib.escapeShellArgs environment}
            rustxng-fastembed &
            pid=$!
            trap 'kill "$pid" 2>/dev/null || true' EXIT
            url=${lib.escapeShellArg settings.embedding_url}
            curl -fsS --max-time 5 --retry 10 --retry-delay 1 --retry-connrefused "$url/healthz"
            rustxng-fastembed --probe
            jq -n --arg model "$MODEL_NAME" '{
              $model, input: ["日本の首都", "東京は日本の首都です", "猫と犬の飼い方"]
            }' | curl -fsS --max-time 30 "$url/v1/embeddings" --json @- |
              jq -e '
                def dot($a; $b): [range(384) as $i | $a[$i] * $b[$i]] | add;
                .data | (map(.index) == [0, 1, 2]) and
                  (map(.embedding) | all(length == 384) and dot(.[0]; .[1]) > dot(.[0]; .[2]))
              '
            touch "$out"
          '';
    };
}
