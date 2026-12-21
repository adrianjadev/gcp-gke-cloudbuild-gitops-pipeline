#!/usr/bin/env python3
"""Generate a looping animated GIF (docs/packet-flow.gif) illustrating the
GKE Cloud Build GitOps CI/CD architecture, packet/artifact hops, and rollback flow.
"""

from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

WIDTH, HEIGHT = 1200, 680
BG = (13, 17, 23)
PANEL = (22, 27, 34)
CARD = (28, 33, 40)
BORDER = (48, 54, 61)
TEXT = (240, 246, 252)
MUTED = (139, 148, 158)
BLUE = (88, 166, 255)
PURPLE = (188, 140, 255)
AMBER = (240, 136, 62)
GREEN = (63, 185, 80)


def load_font(size: int, bold: bool = False):
    candidates = [
        "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf" if bold else "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
        "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf" if bold else "/usr/share/fonts/truetype/liberation/LiberationSans-Regular.ttf",
        "/System/Library/Fonts/Supplemental/Arial Bold.ttf" if bold else "/System/Library/Fonts/Supplemental/Arial.ttf",
    ]
    for path in candidates:
        if Path(path).exists():
            return ImageFont.truetype(path, size=size)
    return ImageFont.load_default()


FONT_TITLE = load_font(20, bold=True)
FONT_SUB = load_font(12, bold=False)
FONT_ZONE = load_font(12, bold=True)
FONT_CARD = load_font(14, bold=True)
FONT_BODY = load_font(12, bold=False)
FONT_BADGE = load_font(12, bold=True)


def lerp_path(points, t: float):
    """Return (x, y) at normalized progress t in [0, 1] along a polyline."""
    segments = []
    total = 0.0
    for i in range(len(points) - 1):
        x0, y0 = points[i]
        x1, y1 = points[i + 1]
        dist = ((x1 - x0) ** 2 + (y1 - y0) ** 2) ** 0.5
        segments.append((x0, y0, x1, y1, dist))
        total += dist
    if total == 0:
        return points[0]
    target = max(0.0, min(1.0, t)) * total
    acc = 0.0
    for x0, y0, x1, y1, dist in segments:
        if acc + dist >= target and dist > 0:
            local_t = (target - acc) / dist
            return (x0 + (x1 - x0) * local_t, y0 + (y1 - y0) * local_t)
        acc += dist
    return points[-1]


def draw_polyline(draw, points, color, width=3):
    for i in range(len(points) - 1):
        draw.line([points[i], points[i + 1]], fill=color, width=width)


def draw_packet(draw, x, y, color, label=None):
    draw.ellipse((x - 10, y - 10, x + 10, y + 10), fill=(color[0] // 3, color[1] // 3, color[2] // 3))
    draw.ellipse((x - 6, y - 6, x + 6, y + 6), fill=color, outline=TEXT, width=1)
    if label:
        box_w = len(label) * 7 + 14
        bx0 = min(x + 10, WIDTH - box_w - 26)
        draw.rounded_rectangle((bx0, y - 11, bx0 + box_w, y + 11), radius=5, fill=(13, 17, 23), outline=color, width=1)
        draw.text((bx0 + 7, y - 7), label, fill=TEXT, font=FONT_SUB)


def draw_base(draw, phase_banner: str, phase_color, active_cards: set):
    draw.rectangle((0, 0, WIDTH, HEIGHT), fill=BG)

    # Header
    draw.rounded_rectangle((20, 16, 1180, 74), radius=10, fill=PANEL, outline=BORDER, width=2)
    draw.text((38, 25), "GKE GitOps CI/CD Pipeline with Cloud Build (GSP1077)", fill=TEXT, font=FONT_TITLE)
    draw.text((38, 50), "Declarative Terraform Infrastructure + Dual-Repo GitOps CI/CD + Deterministic Rollback", fill=MUTED, font=FONT_SUB)

    # Phase status pill
    draw.rounded_rectangle((740, 28, 1164, 62), radius=14, fill=(18, 26, 36), outline=phase_color, width=2)
    draw.ellipse((754, 40, 764, 50), fill=phase_color)
    draw.text((772, 37), phase_banner, fill=TEXT, font=FONT_BADGE)

    # Zones
    zones = [
        ((20, 90, 292, 590), (22, 27, 34), BORDER, "1. DEVELOPER & GITOPS REPOS", MUTED),
        ((326, 90, 856, 356), (17, 27, 39), (31, 111, 235), "2. CLOUD BUILD SERVERLESS CI/CD", BLUE),
        ((326, 382, 856, 590), (27, 20, 38), (137, 87, 229), "3. ARTIFACT REGISTRY & SECRET MANAGER", PURPLE),
        ((890, 90, 1180, 590), (16, 33, 25), (46, 160, 67), "4. GKE RUNTIME (us-east1)", GREEN),
    ]
    for box, fill, outline, title, tcolor in zones:
        draw.rounded_rectangle(box, radius=12, fill=fill, outline=outline, width=2)
        draw.text((box[0] + 16, box[1] + 10), title, fill=tcolor, font=FONT_ZONE)

    def card(key, box, title, lines, accent):
        is_active = key in active_cards
        width = 3 if is_active else 2
        fill = (34, 42, 54) if is_active else CARD
        draw.rounded_rectangle(box, radius=10, fill=fill, outline=accent, width=width)
        draw.text((box[0] + 14, box[1] + 12), title, fill=TEXT, font=FONT_CARD)
        y = box[1] + 36
        for line in lines:
            draw.text((box[0] + 14, y), line, fill=MUTED if line.startswith("branch:") else TEXT, font=FONT_BODY)
            y += 22

    card("dev", (38, 130, 274, 214), "Developer Workstation", ["git push origin main", "Updates app.py & test_app.py"], BLUE)
    card("app", (38, 248, 274, 348), "hello-cloudbuild-app", ["branch: main", "Dockerfile + kubernetes.yaml.tpl", "Triggers CI pipeline"], AMBER)
    card("env_cand", (38, 384, 274, 474), "hello-cloudbuild-env", ["branch: candidate", "Rendered kubernetes.yaml", "Deployment attempt history"], AMBER)
    card("env_prod", (38, 488, 274, 574), "hello-cloudbuild-env", ["branch: production", "Verified live manifest state"], GREEN)

    card("ci", (346, 130, 578, 336), "CI Pipeline (app-repo)", [
        "1. python test_app.py -v",
        "2. docker build (:SHORT_SHA)",
        "3. docker push -> Registry",
        "4. sed render kubernetes.yaml",
        "5. git push -> candidate",
    ], BLUE)

    card("cd", (606, 130, 838, 336), "CD Pipeline (env-repo)", [
        "1. kubectl apply -f manifest",
        "2. rollout status health gate",
        "3. Fetch SSH deploy key",
        "4. Push -> production branch",
        "5. Rebuild = Instant Rollback",
    ], GREEN)

    card("ar", (346, 424, 578, 570), "Artifact Registry", [
        "my-repository (Docker)",
        "hello-cloudbuild:<SHA>",
        "Artifact Analysis auto-scan",
    ], PURPLE)

    card("sm", (606, 424, 838, 570), "Secret Manager & IAM", [
        "ssh_key_secret (RSA key)",
        "Scoped secretAccessor role",
        "container.developer on GKE",
    ], PURPLE)

    card("gke", (910, 130, 1160, 264), "GKE: hello-cloudbuild", [
        "Regional cluster (REGULAR)",
        "Shielded managed nodes",
        "Workload Identity enabled",
    ], GREEN)

    card("svc", (910, 294, 1160, 408), "K8s Service (LoadBalancer)", [
        "External IP :80 -> :8080",
        "Readiness-gated rollout",
    ], GREEN)

    card("pods", (910, 440, 1160, 570), "Flask Workload Pods", [
        "Non-root container user",
        "GET / -> Hello Cloud Build!",
    ], GREEN)

    # Bottom Legend
    draw.rounded_rectangle((20, 612, 1180, 662), radius=10, fill=PANEL, outline=BORDER, width=2)
    legend = [
        (44, BLUE, "CI Build & Push"),
        (230, PURPLE, "Secret Manager SSH & IAM"),
        (480, AMBER, "GitOps candidate Manifest"),
        (740, GREEN, "GKE Rollout & prod Sync"),
    ]
    for lx, col, txt in legend:
        draw.ellipse((lx - 6, 631, lx + 6, 643), fill=col)
        draw.text((lx + 14, 630), txt, fill=TEXT, font=FONT_BODY)
    draw.text((990, 630), "Terraform IaC · GSP1077", fill=MUTED, font=FONT_BODY)


def build_gif(output_path: Path):
    p_dev_app = [(156, 214), (156, 248)]
    p_app_ci = [(274, 294), (310, 294), (310, 218), (346, 218)]
    p_ci_ar = [(462, 336), (462, 424)]
    p_sm_ci = [(650, 424), (650, 370), (538, 370), (538, 336)]
    p_ci_cand = [(346, 312), (308, 312), (308, 430), (274, 430)]
    p_cand_cd = [(274, 452), (314, 452), (592, 350), (592, 232), (606, 232)]
    p_sm_cd = [(722, 424), (722, 336)]
    p_cd_gke = [(838, 196), (910, 196)]
    p_ar_pods = [(578, 554), (594, 554), (594, 582), (874, 582), (874, 504), (910, 504)]
    p_gke_pods = [(1035, 264), (1035, 294), (1035, 408), (1035, 440)]
    p_cd_prod = [(800, 336), (800, 366), (874, 366), (874, 598), (310, 598), (310, 532), (274, 532)]

    phases = [
        ("PHASE 1/5: Code Push & CI Unit Tests", BLUE, {"dev", "app", "ci"}, [(p_dev_app, BLUE, "git push"), (p_app_ci, BLUE, "CI build")]),
        ("PHASE 2/5: Image Build -> Artifact Registry", BLUE, {"ci", "ar", "sm"}, [(p_ci_ar, BLUE, "image:SHA"), (p_sm_ci, PURPLE, "SSH key")]),
        ("PHASE 3/5: Render & Push candidate Manifest", AMBER, {"ci", "env_cand", "cd"}, [(p_ci_cand, AMBER, "k8s.yaml"), (p_cand_cd, AMBER, "CD trigger")]),
        ("PHASE 4/5: GKE Rollout & prod Promotion", GREEN, {"cd", "sm", "gke", "svc", "pods", "env_prod"}, [(p_sm_cd, PURPLE, "SSH key"), (p_cd_gke, GREEN, "kubectl"), (p_ar_pods, GREEN, "pull :SHA"), (p_gke_pods, GREEN, "rollout"), (p_cd_prod, GREEN, "prod sync")]),
        ("PHASE 5/5: 1-Click Rollback via CD Rebuild", PURPLE, {"cd", "gke", "pods", "env_prod"}, [(p_cd_gke, PURPLE, "rollback"), (p_ar_pods, PURPLE, "prior :SHA"), (p_cd_prod, GREEN, "prod sync")]),
    ]

    frames = []
    steps_per_phase = 12
    for banner, pcol, active, flows in phases:
        for step in range(steps_per_phase):
            t = step / float(steps_per_phase - 1)
            img = Image.new("RGB", (WIDTH, HEIGHT), BG)
            draw = ImageDraw.Draw(img)
            draw_base(draw, banner, pcol, active)

            for pts in (p_dev_app, p_app_ci, p_ci_ar, p_sm_ci, p_ci_cand, p_cand_cd, p_sm_cd, p_cd_gke, p_ar_pods, p_cd_prod):
                draw_polyline(draw, pts, (48, 58, 72), width=2)

            for pts, col, lbl in flows:
                draw_polyline(draw, pts, col, width=3)
                px, py = lerp_path(pts, t)
                draw_packet(draw, px, py, col, lbl)

            frames.append(img.convert("P", palette=Image.ADAPTIVE, colors=128))

    output_path.parent.mkdir(parents=True, exist_ok=True)
    frames[0].save(
        output_path,
        save_all=True,
        append_images=frames[1:],
        duration=130,
        loop=0,
        optimize=True,
    )
    print(f"Generated animated GIF: {output_path} ({len(frames)} frames)")


if __name__ == "__main__":
    repo_root = Path(__file__).resolve().parent.parent
    build_gif(repo_root / "docs" / "packet-flow.gif")
