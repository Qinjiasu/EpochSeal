#!/usr/bin/env python3
"""EpochSeal: 注册 Bundle ID，生成 App Store 分发描述文件并下载到 downloads/profiles。"""
import base64
import json
import os
import sys

sys.path.insert(0, "/workspace/handoffs/📱-配置-testflight-内测与-app-store-上架信息/asc")
from asc import get, post, paged  # noqa: E402

IDENT = "com.qgg.epochseal"
NAME = "EpochSeal"
CERT_ID = "388TD3UDKT"
PROFILE_NAME = "EpochSeal AppStore"
OUT_DIR = "/workspace/downloads/profiles"

# 1) Bundle ID
sc, d = get("/v1/bundleIds", {"filter[identifier]": IDENT, "limit": 10})
existing = d.get("data", []) if sc == 200 else []
if existing:
    res_id = existing[0]["id"]
    print("bundle id exists:", res_id, existing[0]["attributes"].get("name"))
else:
    body = {"data": {"type": "bundleIds",
                     "attributes": {"identifier": IDENT, "name": NAME, "platform": "UNIVERSAL"}}}
    sc, d = post("/v1/bundleIds", body)
    print("create bundle id:", sc)
    if sc not in (200, 201):
        print(json.dumps(d, ensure_ascii=False)[:1200])
        sys.exit(1)
    res_id = d["data"]["id"]
    print("bundle id resource:", res_id, d["data"]["attributes"])

# 2) Profile
sc, d = get("/v1/profiles", {"limit": 200})
profiles = d.get("data", []) if sc == 200 else []
hit = [p for p in profiles if p["attributes"].get("name") == PROFILE_NAME]
if hit:
    prof = hit[0]
    print("profile exists:", prof["id"], prof["attributes"].get("profileState"))
else:
    body = {"data": {"type": "profiles",
                     "attributes": {"name": PROFILE_NAME, "profileType": "IOS_APP_STORE"},
                     "relationships": {
                         "bundleId": {"data": {"type": "bundleIds", "id": res_id}},
                         "certificates": {"data": [{"type": "certificates", "id": CERT_ID}]}}}}
    sc, d = post("/v1/profiles", body)
    print("create profile:", sc)
    if sc != 201:
        print(json.dumps(d, ensure_ascii=False)[:1500])
        sys.exit(1)
    prof = d["data"]

a = prof["attributes"]
print("profile:", prof["id"], a["name"], a["profileType"], a["profileState"], a["uuid"])
raw = base64.b64decode(a["profileContent"])

os.makedirs(OUT_DIR, exist_ok=True)
out = os.path.join(OUT_DIR, "epochseal.mobileprovision")
with open(out, "wb") as f:
    f.write(raw)
print("wrote", out, len(raw), "bytes")
os.makedirs("/workspace/.apple-signing/profiles", exist_ok=True)
with open("/workspace/.apple-signing/profiles/epochseal.mobileprovision", "wb") as f:
    f.write(raw)

print(json.dumps({"bundleIdResource": res_id, "profileId": prof["id"], "profileUUID": a["uuid"],
                  "profileState": a["profileState"], "path": out}, ensure_ascii=False))
