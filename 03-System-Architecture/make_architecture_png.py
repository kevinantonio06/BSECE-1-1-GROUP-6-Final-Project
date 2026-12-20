"""Generate architecture.png for the CMPE six-device restaurant system.
Run: uv run --with matplotlib python make_architecture_png.py
"""
from pathlib import Path
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import FancyBboxPatch, FancyArrowPatch

OUT = Path(__file__).with_name("architecture.png")

fig, ax = plt.subplots(figsize=(17, 10), dpi=300)
ax.set_xlim(0, 196)
ax.set_ylim(0, 112)
ax.axis("off")
fig.patch.set_facecolor("#f7f9fc")

C_CLIENT = "#e8f1fb"
C_EDGE = "#e6f4ea"
C_API = "#fff4e0"
C_DB = "#f3e8ff"
C_ERP = "#fde8e8"
EDGE = "#4a5568"


def box(x, y, w, h, fc, title, lines, title_size=10.5, body_size=8.0):
    p = FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.5,rounding_size=1.4",
                       linewidth=1.4, edgecolor=EDGE, facecolor=fc)
    ax.add_patch(p)
    ax.text(x + w / 2, y + h - 2.0, title, ha="center", va="top",
            fontsize=title_size, fontweight="bold", color="#1a202c")
    for i, line in enumerate(lines):
        ax.text(x + w / 2, y + h - 5.2 - i * 3.0, line, ha="center", va="top",
                fontsize=body_size, color="#2d3748")


def arrow(x1, y1, x2, y2, color="#2b6cb0", rad=0.0):
    a = FancyArrowPatch((x1, y1), (x2, y2), arrowstyle="-|>", mutation_scale=14,
                        linewidth=1.7, color=color,
                        connectionstyle=f"arc3,rad={rad}")
    ax.add_patch(a)


ax.text(98, 109, "Freddy Fazbear's Pizzeria Restaurant Management System - Six-Device Architecture",
        ha="center", va="top", fontsize=15.5, fontweight="bold", color="#1a202c")
ax.text(98, 104, "BSECE 1-1, Group 6  |  Tailscale mesh tailab96a8.ts.net  |  web UIs :3000  |  Kong :8000  |  Restaurant API :4000",
        ha="center", va="top", fontsize=9.2, color="#4a5568")

# ---------------- Device 2 ----------------
box(3, 73, 57, 26, C_EDGE, "Device 2 - laptop-j78aqhmc - 100.118.239.37", [], title_size=10.2)
box(5.5, 76, 22, 18, C_CLIENT, "Customer Kiosk", ["nginx :3000", "config.js uses", "location.hostname:8000"], body_size=7.6)
box(30.5, 76, 27, 18, "#d9f2e2", "Kong CE 3.4 (DB-less)", ["proxy :8000", "admin 127.0.0.1:8001", "route /api/v1"], body_size=7.6)
arrow(27.5, 85, 30.5, 85, color="#2f855a")
ax.text(29, 86.4, "same host", ha="center", fontsize=6.6, color="#2f855a", fontweight="bold")

# ---------------- Devices 3 to 6 ----------------
box(3, 55, 37, 12.5, C_CLIENT, "Device 3 - johns-macbook-air (macOS)", ["100.83.133.63", "Cashier POS | nginx :3000"], title_size=9, body_size=7.6)
box(3, 40, 37, 12.5, C_CLIENT, "Device 4 - laptop-4fi9pue0", ["100.114.95.69", "Kitchen Display System | nginx :3000"], title_size=9, body_size=7.6)
box(3, 25, 37, 12.5, C_CLIENT, "Device 5 - desktop-bg8kfd4", ["100.88.45.23", "Order Monitor | nginx :3000"], title_size=9, body_size=7.6)
box(3, 10, 37, 12.5, C_CLIENT, "Device 6 - desktop-mi4au3c", ["100.70.163.86", "Employee Portal | nginx :3000"], title_size=9, body_size=7.6)

# arrows from devices 3-6 to Kong
for y in (61.2, 46.2, 31.2, 16.2):
    arrow(40, y, 44.5, 76, color="#2b6cb0", rad=0.0)
ax.text(52.5, 68.5, "http :8000 /api/v1", ha="center", fontsize=8, color="#2b6cb0", fontweight="bold")

# ---------------- Device 1 ----------------
box(71, 8, 57, 91, C_API, "Device 1 - win10-04192025 - 100.105.53.114", [], title_size=10.2)
box(74, 83, 51, 12, C_CLIENT, "Admin Dashboard", ["nginx :3000  |  web/config.js NODES for health bar"], title_size=9.4, body_size=7.8)
box(74, 72.5, 51, 8, "#eef0f3", "nginx /api/ reverse proxy", ["proxies /api/ to restaurant-api:4000"], title_size=9, body_size=7.6)
box(74, 45, 51, 22, "#ffe8c2", "Restaurant API - Node.js 20", ["server.js + erpnext.js | port 4000", "pricing, VAT, tables, stock, employees", "order states, ERPNext queue", "POST /api/v1/health/probe"], title_size=9.6, body_size=7.8)
arrow(99.5, 83, 99.5, 80.5, color="#2f855a")
arrow(99.5, 72.5, 99.5, 67, color="#2f855a")

# Kong -> API
arrow(57.5, 80, 74, 58, color="#2f855a", rad=-0.1)
ax.text(61.5, 63.2, "http :4000", ha="center", fontsize=7.8, color="#2f855a", fontweight="bold")
ax.text(61.5, 60.4, "/api/v1", ha="center", fontsize=7.8, color="#2f855a", fontweight="bold")
ax.text(61.5, 57.6, "strip_path: false", ha="center", fontsize=7.0, color="#2f855a")

# Device 1 notes inside container
ax.text(99.5, 38, "Data is stored only on Device 1. Frontends are stateless nginx pages.",
        ha="center", fontsize=7.8, color="#744210", style="italic")
ax.text(99.5, 32.5, "Docker Compose: restaurant-api + web (nginx) with health checks.",
        ha="center", fontsize=7.8, color="#744210", style="italic")
ax.text(99.5, 27, "nginx :3000  ->  /api/ proxy  ->  restaurant-api:4000",
        ha="center", fontsize=7.8, color="#744210", style="italic")

# ---------------- Database ----------------
box(143, 76, 50, 23, C_DB, "api-data/db.json", ["orders, availability, inventory,", "employees, restocks, erpQueue, hrQueue,", "seq, empSeq, restockSeq", "written atomically via tmp + rename"], title_size=10.2, body_size=8.2)
arrow(125, 59, 146, 78, color="#6b46c1", rad=-0.08)
ax.text(137, 70.5, "read / write", ha="center", fontsize=8, color="#6b46c1", fontweight="bold")

# ---------------- ERPNext ----------------
box(143, 34, 50, 24, C_ERP, "ERPNext REST API (HTTPS)", ["token auth, 8 s timeout", "Item and Item Price refresh", "Bin levels, Stock Reconciliation", "Sales Invoice on completed paid order", "Stock Entry Issue / Receipt, HRMS Checkin"], title_size=10.0, body_size=8.0)
arrow(125, 50, 143, 46, color="#c53030", rad=-0.05)
ax.text(135.5, 45.5, "ERPNext sync\nevery 30 s", ha="center", fontsize=7.0, color="#c53030", fontweight="bold")

# Footer
ax.text(98, 3.2,
        "Microservices boundary: each service is a separate device, separate Docker Compose project, separate container and process. No shared folders between devices.",
        ha="center", fontsize=8.6, color="#4a5568", style="italic")

plt.tight_layout()
fig.savefig(OUT, dpi=300, facecolor=fig.get_facecolor(), bbox_inches="tight")
print("wrote", OUT)
