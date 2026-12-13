#!/usr/bin/env python3
"""تشغيل workflow من ComfyUI من التيرمنال.

المطلوب: ComfyUI شغال على http://127.0.0.1:8188 (شغله بـ python main.py).
مفيش أي مكتبة خارجية، كله من مكتبة بايثون القياسية.

أمثلة:
  python3 run_workflow.py --prompt "cinematic portrait, soft window light"
  python3 run_workflow.py --batch scenes.txt --width 1080 --height 1920
  python3 run_workflow.py --workflow my_style.json --prompt "..." --seed 42
"""
import argparse
import copy
import json
import random
import sys
import time
import urllib.error
import urllib.request

DEFAULT_WORKFLOW = "workflow_api_sdxl.json"
SAMPLER_NODE = "3"  # عقدة KSampler في الـ workflow الافتراضي


def load_workflow(path):
    with open(path, encoding="utf-8") as f:
        return json.load(f)


def text_node_ids(workflow):
    """يرجع (عقدة البرومبت الإيجابي، عقدة البرومبت السلبي) من الـ workflow."""
    sampler = workflow.get(SAMPLER_NODE) or next(
        (node for node in workflow.values() if node.get("class_type") == "KSampler"),
        None,
    )
    if sampler is None:
        sys.exit("مفيش عقدة KSampler في الـ workflow، تأكد إن الملف بصيغة API.")
    positive = sampler["inputs"]["positive"][0]
    negative = sampler["inputs"]["negative"][0]
    return positive, negative


def post_prompt(server, workflow, client_id):
    payload = {"prompt": workflow, "client_id": client_id}
    data = json.dumps(payload).encode("utf-8")
    req = urllib.request.Request(
        server.rstrip("/") + "/prompt",
        data=data,
        headers={"Content-Type": "application/json"},
    )
    with urllib.request.urlopen(req, timeout=60) as resp:
        return json.loads(resp.read().decode("utf-8"))


def wait_for(server, prompt_id, timeout):
    deadline = time.time() + timeout
    while time.time() < deadline:
        try:
            with urllib.request.urlopen(
                server.rstrip("/") + "/history/" + prompt_id, timeout=30
            ) as resp:
                history = json.loads(resp.read().decode("utf-8"))
        except urllib.error.URLError:
            time.sleep(1)
            continue
        if prompt_id in history:
            return history[prompt_id]
        time.sleep(1)
    sys.exit("خلص الوقت قبل ما الصورة تطلع. بص على نافذة ComfyUI، غالباً فيه خطأ في الـ workflow.")


def saved_images(result):
    files = []
    for output in result.get("outputs", {}).values():
        for image in output.get("images", []):
            files.append(image.get("subfolder") or image.get("filename"))
    return files


def read_prompts(args):
    if args.batch:
        prompts = []
        with open(args.batch, encoding="utf-8") as f:
            for line in f:
                line = line.strip()
                if line and not line.startswith("#"):
                    prompts.append(line)
        if not prompts:
            sys.exit("ملف البرومبتات فاضي: " + args.batch)
        return prompts
    if args.prompt:
        return [args.prompt]
    return [None]


def main():
    parser = argparse.ArgumentParser(description="تشغيل workflow من ComfyUI من التيرمنال")
    parser.add_argument("--workflow", default=DEFAULT_WORKFLOW, help="ملف الـ workflow بصيغة API")
    parser.add_argument("--prompt", help="البرومبت الإيجابي")
    parser.add_argument("--negative", help="البرومبت السلبي (اختياري)")
    parser.add_argument("--batch", help="ملف فيه برومبت في كل سطر")
    parser.add_argument("--seed", type=int, default=0, help="0 يعني seed عشوائي كل مرة")
    parser.add_argument("--width", type=int, help="عرض الصورة")
    parser.add_argument("--height", type=int, help="طول الصورة")
    parser.add_argument("--server", default="http://127.0.0.1:8188")
    parser.add_argument("--timeout", type=int, default=900, help="أقصى وقت انتظار بالثواني")
    args = parser.parse_args()

    base = load_workflow(args.workflow)
    positive_id, negative_id = text_node_ids(base)
    prompts = read_prompts(args)

    for index, prompt in enumerate(prompts, start=1):
        workflow = copy.deepcopy(base)
        if prompt:
            workflow[positive_id]["inputs"]["text"] = prompt
        if args.negative:
            workflow[negative_id]["inputs"]["text"] = args.negative
        if args.seed:
            workflow[SAMPLER_NODE]["inputs"]["seed"] = args.seed
        else:
            workflow[SAMPLER_NODE]["inputs"]["seed"] = random.randint(1, 2**31 - 1)
        if args.width:
            workflow["5"]["inputs"]["width"] = args.width
        if args.height:
            workflow["5"]["inputs"]["height"] = args.height

        label = f"[{index}/{len(prompts)}]"
        try:
            queued = post_prompt(args.server, workflow, "run_workflow")
        except urllib.error.URLError as exc:
            sys.exit(
                f"{label} مش عارف أوصل لـ ComfyUI على {args.server}. شغله الأول بـ python main.py ({exc})"
            )

        prompt_id = queued.get("prompt_id")
        if not prompt_id:
            sys.exit(f"{label} ComfyUI رفض الـ workflow: {json.dumps(queued, ensure_ascii=False)}")

        result = wait_for(args.server, prompt_id, args.timeout)
        files = saved_images(result)
        print(f"{label} تم. الصور: {', '.join(files) if files else 'مفيش صور في الناتج'}")

    print("خلصت. الصور في مجلد ComfyUI/output")


if __name__ == "__main__":
    main()
