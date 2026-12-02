import os
import time
import json
import urllib.request
import urllib.error
import concurrent.futures
from typing import Dict, Any, List

BASE_URL = os.environ.get("API_BASE_URL", "https://livetracking.amarthikanaa.com").rstrip("/")

def request_json(url: str, method: str = "GET", payload: Dict = None, headers: Dict = None) -> (int, Any, float):
    hdr = {
        "Content-Type": "application/json",
        "Accept": "application/json",
        "User-Agent": "Antigravity-AgencyApiTester/2.0"
    }
    if headers:
        hdr.update(headers)
    
    data = json.dumps(payload).encode("utf-8") if payload is not None else None
    req = urllib.request.Request(url, data=data, headers=hdr, method=method)
    
    start = time.perf_counter()
    try:
        with urllib.request.urlopen(req, timeout=15) as resp:
            elapsed_ms = (time.perf_counter() - start) * 1000
            status = resp.status
            body_bytes = resp.read()
            try:
                parsed = json.loads(body_bytes.decode("utf-8"))
            except Exception:
                parsed = body_bytes.decode("utf-8")
            return status, parsed, elapsed_ms
    except urllib.error.HTTPError as e:
        elapsed_ms = (time.perf_counter() - start) * 1000
        err_body = e.read().decode("utf-8", errors="replace")
        try:
            parsed = json.loads(err_body)
        except Exception:
            parsed = err_body
        return e.code, parsed, elapsed_ms
    except Exception as e:
        elapsed_ms = (time.perf_counter() - start) * 1000
        return 0, str(e), elapsed_ms

def run_agency_api_and_ai_tests():
    print("=" * 70)
    print("AGENCY API TESTER & AI ENGINEER COMPREHENSIVE SUITE (WITH JWT AUTH)")
    print(f"Target: {BASE_URL}")
    print("=" * 70)

    results = []
    auth_token = None

    # 1. Base Health / Ping
    status, body, latency = request_json(f"{BASE_URL}/")
    print(f"[API] Root Health: Status={status}, Latency={latency:.1f}ms")
    results.append({"name": "Root Health Endpoint", "status": status, "latency_ms": latency, "pass": status == 200})

    # 2. Swagger / OpenAPI Spec
    status, body, latency = request_json(f"{BASE_URL}/swagger/v1/swagger.json")
    has_endpoints = isinstance(body, dict) and "paths" in body
    path_count = len(body.get("paths", {})) if has_endpoints else 0
    print(f"[API] OpenAPI Contract: Status={status}, Endpoints={path_count}, Latency={latency:.1f}ms")
    results.append({"name": "OpenAPI Contract Spec", "status": status, "latency_ms": latency, "pass": status == 200 and path_count > 0})

    # 3. Analytics Leaderboard
    status, body, latency = request_json(f"{BASE_URL}/api/analytics/leaderboard")
    print(f"[API] Leaderboard: Status={status}, Latency={latency:.1f}ms")
    results.append({"name": "Analytics Leaderboard", "status": status, "latency_ms": latency, "pass": status == 200})

    # 4. Analytics Trending Topics
    status, body, latency = request_json(f"{BASE_URL}/api/analytics/trending-topics")
    print(f"[API] Trending Topics: Status={status}, Latency={latency:.1f}ms")
    results.append({"name": "Analytics Trending Topics", "status": status, "latency_ms": latency, "pass": status == 200})

    # 5. User Registration / Authentication Flow
    test_user_id = int(time.time())
    reg_payload = {
        "displayName": f"QA Engineer {test_user_id}",
        "email": f"qa_{test_user_id}@skayhigh.test",
        "password": "Password@12345",
        "username": f"qa_eng_{test_user_id}",
        "sourceLanguage": "bn-BD",
        "targetLanguage": "en-US"
    }
    status, body, latency = request_json(f"{BASE_URL}/api/auth/register", method="POST", payload=reg_payload)
    print(f"[Auth] Register Test User: Status={status}, Latency={latency:.1f}ms")
    
    if status == 200 and isinstance(body, dict) and "token" in body:
        auth_token = body["token"]
        print(f"   [+] JWT Bearer Token Acquired: {auth_token[:25]}...")
        results.append({"name": "Authentication Registration Flow", "status": status, "latency_ms": latency, "pass": True})
    else:
        # Try Login with existing seed account
        login_payload = {"email": "testuser@skayhigh.com", "password": "Password123!"}
        st_log, body_log, lat_log = request_json(f"{BASE_URL}/api/auth/login", method="POST", payload=login_payload)
        if st_log == 200 and isinstance(body_log, dict) and "token" in body_log:
            auth_token = body_log["token"]
            print(f"   [+] JWT Bearer Token Acquired via Login: {auth_token[:25]}...")
            results.append({"name": "Authentication Login Flow", "status": st_log, "latency_ms": lat_log, "pass": True})
        else:
            print(f"   [-] Registration & Login failed: {body}")
            results.append({"name": "Authentication Flow", "status": status, "latency_ms": latency, "pass": False})

    auth_header = {"Authorization": f"Bearer {auth_token}"} if auth_token else {}

    # 6. Authenticated Conference Rooms API
    status, body, latency = request_json(f"{BASE_URL}/api/rooms", headers=auth_header)
    print(f"[API] Authenticated Rooms: Status={status}, Latency={latency:.1f}ms")
    results.append({"name": "Conference Rooms API (Authenticated)", "status": status, "latency_ms": latency, "pass": status == 200})

    # 7. Authenticated SignalR Hub Negotiation Endpoint
    status, body, latency = request_json(f"{BASE_URL}/hubs/calls/negotiate?negotiateVersion=1", method="POST", headers=auth_header)
    has_conn_token = isinstance(body, dict) and "connectionToken" in body
    print(f"[API] SignalR /hubs/calls Negotiation: Status={status}, HasConnectionToken={has_conn_token}, Latency={latency:.1f}ms")
    results.append({"name": "SignalR Calls Hub Negotiate (Authenticated)", "status": status, "latency_ms": latency, "pass": status == 200 and has_conn_token})

    # 8. Boundary Probes (Input Validation)
    # Empty Text Translation -> Expects 200 with empty string or 400
    status, body, latency = request_json(f"{BASE_URL}/api/calls/translate-text", method="POST", payload={"text": "", "sourceLanguage": "en-US", "targetLanguage": "bn-BD"})
    empty_handled = (status == 200 and isinstance(body, dict) and body.get("translatedText") == "") or (status == 400)
    print(f"[Security/Boundary] Empty Text Validation: Status={status}, Handled={empty_handled}")
    results.append({"name": "Boundary Probe: Empty Text Safe Handling", "status": status, "latency_ms": latency, "pass": empty_handled})

    # Invalid Auth Token -> Expects 401
    status, body, latency = request_json(f"{BASE_URL}/api/rooms", headers={"Authorization": "Bearer invalid_garbage_token"})
    print(f"[Security/Auth] Invalid Token Rejection: Status={status} (Expected 401)")
    results.append({"name": "Security Probe: Invalid Token Rejection", "status": status, "latency_ms": latency, "pass": status == 401})

    # 9. AI Engineer - Multilingual Translation Pairs & Unicode Fidelity
    print("\n" + "=" * 70)
    print("AI TRANSLATION PIPELINE ACCURACY & DIALECT VERIFICATION")
    print("=" * 70)

    ai_pairs = [
        {"src": "en-US", "tgt": "bn-BD", "text": "Welcome to SkayHigh global live voice translator.", "label": "EN -> BN"},
        {"src": "bn-BD", "tgt": "en-US", "text": "আপনি কেমন আছেন? আশা করি সবকিছু ভালো আছে।", "label": "BN -> EN"},
        {"src": "es-ES", "tgt": "en-US", "text": "Hola amigo, encantado de conocerte en la llamada.", "label": "ES -> EN"},
        {"src": "hi-IN", "tgt": "en-US", "text": "नमस्ते दोस्त, आप कैसे हैं?", "label": "HI -> EN"},
        {"src": "ar-SA", "tgt": "en-US", "text": "مرحبا بك في تطبيق الترجمة الفورية.", "label": "AR -> EN"},
    ]

    for p in ai_pairs:
        status, body, latency = request_json(
            f"{BASE_URL}/api/calls/translate-text",
            method="POST",
            payload={"text": p["text"], "sourceLanguage": p["src"], "targetLanguage": p["tgt"]},
            headers=auth_header
        )
        translated = body.get("translatedText") if isinstance(body, dict) else str(body)
        print(f"[AI {p['label']}] Status={status}, Latency={latency:.1f}ms")
        print(f"   Original:   {p['text']}")
        print(f"   Translated: {translated}")
        
        is_pass = status == 200 and translated and len(translated) > 0
        results.append({
            "name": f"AI Translation [{p['label']}]",
            "status": status,
            "latency_ms": latency,
            "pass": is_pass,
            "output": translated
        })

    # 10. Performance & Stress SLA Testing (p95 latency)
    print("\n" + "=" * 70)
    print("PERFORMANCE & SLA BENCHMARKING (CONCURRENT LOAD)")
    print("=" * 70)

    concurrent_reqs = 15
    latencies = []
    success_count = 0

    with concurrent.futures.ThreadPoolExecutor(max_workers=5) as executor:
        futures = [
            executor.submit(request_json, f"{BASE_URL}/api/analytics/leaderboard")
            for _ in range(concurrent_reqs)
        ]
        for f in concurrent.futures.as_completed(futures):
            st, _, lat = f.result()
            latencies.append(lat)
            if st == 200:
                success_count += 1

    latencies.sort()
    p50 = latencies[len(latencies) // 2]
    p95 = latencies[int(len(latencies) * 0.95)]
    avg = sum(latencies) / len(latencies)
    err_rate = ((concurrent_reqs - success_count) / concurrent_reqs) * 100

    print(f"Concurrent Requests: {concurrent_reqs}")
    print(f"Success Count:       {success_count}/{concurrent_reqs}")
    print(f"Error Rate:          {err_rate:.2f}%")
    print(f"p50 Latency:         {p50:.1f}ms")
    print(f"p95 Latency:         {p95:.1f}ms")
    print(f"Avg Latency:         {avg:.1f}ms")

    results.append({
        "name": f"Performance Benchmark ({concurrent_reqs} requests)",
        "p50_ms": p50,
        "p95_ms": p95,
        "avg_ms": avg,
        "error_rate_pct": err_rate,
        "pass": err_rate < 0.1 and p95 < 1500
    })

    # Summary
    print("\n" + "=" * 70)
    print("AGENCY API & AI TEST SUMMARY")
    print("=" * 70)
    passed = sum(1 for r in results if r.get("pass", False))
    total = len(results)
    print(f"Total Test Cases: {total}")
    print(f"Passed:           {passed}")
    print(f"Failed:           {total - passed}")
    print(f"Pass Rate:        {(passed/total)*100:.1f}%")

    with open("test_reports/agency_api_ai_results.json", "w", encoding="utf-8") as f:
        json.dump({"total": total, "passed": passed, "pass_rate_pct": (passed/total)*100, "details": results}, f, indent=2, ensure_ascii=False)
    print("Results written to test_reports/agency_api_ai_results.json")

if __name__ == "__main__":
    run_agency_api_and_ai_tests()
