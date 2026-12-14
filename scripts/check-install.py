"""Run inside the disposable API container; no Ollama model download is required."""
import json
import time
from urllib.request import Request, urlopen

from mm.store import transaction


def request(url, data=None):
    payload = json.dumps(data).encode() if data is not None else None
    with urlopen(Request(url, data=payload, headers={"Content-Type": "application/json"}), timeout=10) as res:
        return json.load(res)


api = "http://localhost:8080"
assert request("http://hermes:8080/health")["ready"]
capabilities = request("http://trainer:8090/capabilities")
assert any(r["platform"] == "CPU" and r["method"] == "LoRA" for r in capabilities["runners"])
assert request(api + "/api/projects") == [], "Fresh install contains pre-existing projects"
project = request(api + "/api/projects", dict(name="Release rehearsal", domain="QA", owner="QA", purpose="Check the installer"))
# Seed a simulated published model to exercise the API -> queue -> worker path.
manifest = dict(version=1, mode="simulated", candidate=dict(
    contract=dict(input_field="ticket", fields=["category"]), examples=[dict(category="test_environment")],
))
with transaction(True) as db:
    db.execute("INSERT INTO versions(project,version,manifest) VALUES(?,1,?)", (project["id"], json.dumps(manifest)))
run = request(api + "/v1/workflows/" + project["workflow"] + "/invoke", {"ticket": "test fixture"})
for _ in range(60):
    status = request(api + run["status_url"])
    if status["status"] == "succeeded":
        assert status["result"] == {"category": "test_environment"}, status
        break
    if status["status"] == "failed":
        raise RuntimeError(status["error"])
    time.sleep(1)
else:
    raise TimeoutError("Worker did not complete the invocation")
