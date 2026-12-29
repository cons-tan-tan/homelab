{
  fetchurl,
  linkFarm,
  modelName,
}:
let
  revision = "614241f622f53c4eeff9890bdc4f31cfecc418b3";
  file =
    path: hash:
    fetchurl {
      url = "https://huggingface.co/${modelName}/resolve/${revision}/${path}";
      inherit hash;
    };
in
linkFarm "multilingual-e5-small-int8" {
  "model.onnx" =
    file "onnx/model_qint8_avx512_vnni.onnx" "sha256-3Udt0MJRTpub6DrrOFP6wHY+C99KcWRUB1h9d8SKLYg=";
  "tokenizer.json" = file "tokenizer.json" "sha256-C0Sp17UcPGJiZkDNoOLC9w/azcJbu9aAODadFOvfTDk=";
  "tokenizer_config.json" =
    file "tokenizer_config.json" "sha256-oda8hzSm9jXcFYUIvvAA+OLlp1nH2S+YSyyG5f9TQls=";
  "special_tokens_map.json" =
    file "special_tokens_map.json" "sha256-0FSX8dpSxeCVVMDNh0A3oIPh3Buc/UgDTRxxfxr8B6c=";
  "config.json" = file "config.json" "sha256-aRN3Nsq4uJA6B/6K+q/dolqsVUFaEqVdG/+p9YGr+Vk=";
}
