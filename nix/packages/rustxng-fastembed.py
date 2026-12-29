"""Loopback-only embedding endpoint for RustXNG's Web result ranking."""

import http.client
import json
import os
import sys
from http.server import BaseHTTPRequestHandler, HTTPServer

ADDRESS = ("127.0.0.1", 18998)
MODEL = os.environ["MODEL_NAME"]


def load_model():
    from fastembed import TextEmbedding
    from fastembed.common.model_description import ModelSource, PoolingType

    TextEmbedding.add_custom_model(
        model=MODEL,
        sources=ModelSource(hf=MODEL),
        model_file="model.onnx",
        dim=384,
        pooling=PoolingType.MEAN,
        normalization=True,
    )
    # FastEmbed otherwise creates a temporary cache even for local models.
    model_dir = os.environ["MODEL_DIR"]
    return TextEmbedding(
        model_name=MODEL,
        specific_model_path=model_dir,
        cache_dir=model_dir,
        local_files_only=True,
        providers=["CPUExecutionProvider"],
        threads=2,
    )


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path != "/healthz":
            return self.send_error(404)
        self.send_response(204)
        self.end_headers()

    def do_POST(self):
        if self.path != "/v1/embeddings":
            return self.send_error(404)
        try:
            length = int(self.headers.get("Content-Length", "0"))
            if not 0 < length <= 1024 * 1024:
                return self.send_error(413)
            request = json.loads(self.rfile.read(length))
        except ValueError:
            return self.send_error(400)
        if not isinstance(request, dict) or request.get("model") != MODEL:
            return self.send_error(400)
        texts = request.get("input")
        if not isinstance(texts, list) or not texts:
            return self.send_error(400)
        if not all(isinstance(text, str) for text in texts):
            return self.send_error(400)

        # RustXNG sends the query first, then each title and snippet. Index
        # imports send documents only and must not use this endpoint.
        inputs = ["query: " + texts[0]]
        inputs.extend("passage: " + text for text in texts[1:])
        vectors = self.server.model.embed(inputs, batch_size=16)
        data = [
            {"index": i, "embedding": vector.tolist()}
            for i, vector in enumerate(vectors)
        ]
        body = json.dumps({"data": data}).encode()
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)


if __name__ == "__main__":
    if sys.argv[1:] == ["--probe"]:
        client = http.client.HTTPConnection(*ADDRESS, timeout=2)
        client.request("GET", "/healthz")
        sys.exit(0 if client.getresponse().status == 204 else 1)

    # Run one batch at a time to bound memory use under concurrent searches.
    with HTTPServer(ADDRESS, Handler) as server:
        server.model = load_model()
        server.serve_forever()
