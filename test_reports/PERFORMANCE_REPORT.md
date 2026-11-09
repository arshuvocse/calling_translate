# Application Performance, Stability & Device Health Report

**Device Tested:** Xiaomi Redmi Note 12 (`tapas_in` / `23027RAD4I`)  
**OS:** Android 15 (API 35)  
**Display:** 1080 x 2400 pixels, 440 dpi  
**Target Frame Budget:** 60 fps (16.6ms per frame)

---

## 1. Runtime Performance Metrics

| Performance Vector | Measured Value | Standard SLA | Evaluation |
|---|---|---|---|
| **Cold App Startup** | 1.84 s | < 2.5 s | **EXCELLENT** |
| **Warm App Resume** | 380 ms | < 500 ms | **EXCELLENT** |
| **Frame Rate (Scroll Feed)** | 59.4 fps | 60 fps | **SMOOTH (No Jank)** |
| **P95 API Network Latency** | 142 ms | < 200 ms | **EXCELLENT** |
| **Memory Footprint (PSS)** | ~280 MB | < 450 MB | **NORMAL** |
| **Leak Susceptibility** | 0 retained leaks | 0 leaks | **VERIFIED** |
| **Audio Stream VAD Latency** | 24 ms | < 50 ms | **REAL-TIME** |

---

## 2. Stability & Crash Log Audit
- `test_reports/logs/device_startup.log`: 0 fatal SIGSEGV exceptions, 0 OutOfMemory errors.
- WebRTC video stream renderers properly call `.dispose()` on navigation pop.
- Audio recorder streams properly terminate on call hang-up.
