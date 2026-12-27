import http.server, ssl, json, struct, sys, re
n = 0
class H(http.server.BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    def log_message(self, *a): pass
    def out(self, code, body):
        self.send_response(code); self.send_header("Content-Length", str(len(body))); self.end_headers()
        if self.command != "HEAD": self.wfile.write(body)
    def do_HEAD(self): print("HEAD", self.headers["Host"], flush=True); self.out(404, b"")
    def do_POST(self):
        global n
        body = self.rfile.read(int(self.headers["Content-Length"]))
        if "elevenlabs" in self.headers["Host"]:
            n += 1
            pcm = body.split(b"application/octet-stream\r\n\r\n")[1].rsplit(b"\r\n--", 1)[0]
            s = struct.unpack("<%dh" % (len(pcm) // 2), pcm[:len(pcm) // 2 * 2])
            print("STT", self.path, "key", self.headers["xi-api-key"], "seconds %.2f" % (len(s) / 16000), "peak", max(map(abs, s), default=0), re.findall(rb'name="(\w+)"\r\n\r\n(\S+)', body), flush=True)
            self.out(200, json.dumps({"language_code": "eng", "language_probability": 1, "text": f"um, hello, uh, number {n}", "words": []}).encode())
        else:
            print("GEMINI", self.path, "key", self.headers["x-goog-api-key"], json.loads(body)["contents"], json.loads(body)["generationConfig"], flush=True)
            if n == 2: return self.out(500, b"{}")
            self.out(200, json.dumps({"candidates": [{"content": {"parts": [{"text": f"Hello number {n}."}]}, "finishReason": "STOP"}]}).encode())
s = http.server.ThreadingHTTPServer(("127.0.0.1", 443), H)
c = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER); c.load_cert_chain("/tmp/e2e/leaf.pem", "/tmp/e2e/leaf.key")
s.socket = c.wrap_socket(s.socket, server_side=True); s.serve_forever()
