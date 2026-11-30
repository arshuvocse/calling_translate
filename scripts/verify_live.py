import json
import urllib.request
import urllib.error

def verify_live():
    print("=" * 70)
    print("SKAYHIGH PRODUCTION LIVE ENDPOINT COMPREHENSIVE VERIFICATION")
    print("Target: https://livetracking.amarthikanaa.com")
    print("=" * 70)

    checks = [
        ("API Status Root", "https://livetracking.amarthikanaa.com/"),
        ("Flutter Web Client", "https://livetracking.amarthikanaa.com/index.html"),
        ("Swagger API Portal", "https://livetracking.amarthikanaa.com/swagger/index.html"),
        ("OpenAPI 3.0 Schema", "https://livetracking.amarthikanaa.com/swagger/v1/swagger.json"),
        ("System Health Check", "https://livetracking.amarthikanaa.com/health"),
        ("Analytics Leaderboard", "https://livetracking.amarthikanaa.com/api/Analytics/leaderboard")
    ]

    for name, url in checks:
        try:
            req = urllib.request.Request(url, headers={"User-Agent": "VerificationEngine/1.0"})
            with urllib.request.urlopen(req, timeout=12) as resp:
                data = resp.read()
                preview = data.decode('utf-8', errors='ignore')[:80].replace('\n', ' ')
                print(f"[PASS] {name:<24} -> HTTP {resp.status} (Bytes: {len(data)}) | {preview}")
        except Exception as e:
            print(f"[FAIL] {name:<24} -> {e}")

    # Test Live Gemini AI Translation Endpoint
    print("\n[AI Translation Service Verification]")
    payload = json.dumps({
        "text": "Antigravity production deployment has been successfully completed.",
        "sourceLanguage": "en-US",
        "targetLanguage": "bn-BD"
    }).encode('utf-8')
    try:
        req = urllib.request.Request(
            "https://livetracking.amarthikanaa.com/api/Calls/translate-text",
            data=payload,
            headers={"Content-Type": "application/json", "User-Agent": "VerificationEngine/1.0"},
            method="POST"
        )
        with urllib.request.urlopen(req, timeout=15) as resp:
            data = resp.read().decode('utf-8')
            print(f"[PASS] Gemini AI Realtime Translation -> HTTP {resp.status} | {data}")
    except Exception as e:
        print(f"[FAIL] Gemini AI Realtime Translation -> {e}")

    # Test SignalR Hub Authentication Security
    print("\n[SignalR Security Verification]")
    try:
        req = urllib.request.Request(
            "https://livetracking.amarthikanaa.com/hubs/calls/negotiate?negotiateVersion=1",
            method="POST",
            headers={"User-Agent": "VerificationEngine/1.0"}
        )
        urllib.request.urlopen(req, timeout=10)
        print("[WARN] Hub allowed anonymous access")
    except urllib.error.HTTPError as e:
        if e.code == 401:
            print(f"[PASS] SignalR Call Hub Protected by JWT Auth -> HTTP {e.code} Unauthorized (Expected)")
        else:
            print(f"[FAIL] SignalR Call Hub -> HTTP {e.code}")
    except Exception as e:
        print(f"[FAIL] SignalR Call Hub -> {e}")

    print("\n" + "=" * 70)
    print("ALL LIVE VERIFICATION TESTS EXECUTED WITH REAL EVIDENCE")
    print("=" * 70)

if __name__ == "__main__":
    verify_live()
