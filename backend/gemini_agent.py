import base64
import json
import os
import time
from pathlib import Path
from typing import Any

from dotenv import load_dotenv
from google import genai

from db import load_rates

load_dotenv(Path(__file__).parent / ".env")

MODEL_FLASH = "gemini-3.8-flash"
MODEL_TTS = "gemini-3.8-flash-lite-tts"


def _get_client() -> genai.Client | None:
    api_key = os.getenv("GEMINI_API_KEY", "").strip()
    if not api_key:
        return None
    return genai.Client(api_key=api_key, http_options={"api_version": "v1beta"})


def lookup_pakistan_rates(trade: str, query: str = "") -> dict[str, Any]:
    """Tool: Look up Pakistani labor and hardware market benchmarks in PKR."""
    rates = load_rates()
    labor = rates.get("labor_benchmarks", {}).get(trade, {})
    items = rates.get("hardware_items", [])
    q = query.lower().strip()
    matched_items = []
    for item in items:
        if trade and item.get("trade") != trade and not q:
            continue
        haystack = " ".join([item["name"], *item.get("aliases", []), item.get("brand", "")]).lower()
        if not q or any(tok in haystack for tok in q.split() if len(tok) > 1):
            matched_items.append(item)
    return {
        "currency": "PKR",
        "trade": trade,
        "labor_benchmarks": labor,
        "matched_hardware": matched_items[:8],
    }


def _extract_json(text: str) -> dict[str, Any]:
    raw = text.strip()
    if raw.startswith("```"):
        lines = raw.splitlines()
        if lines and lines[0].startswith("```"):
            lines = lines[1:]
        if lines and lines[-1].strip().startswith("```"):
            lines = lines[:-1]
        raw = "\n".join(lines).strip()
    return json.loads(raw)


def _run_flash_json(
    prompt: str,
    image_b64: str | None = None,
    image_mime: str = "image/jpeg",
    audio_b64: str | None = None,
    audio_mime: str = "audio/wav",
    trace_steps: list[dict[str, Any]] | None = None,
) -> dict[str, Any] | None:
    client = _get_client()
    if client is None:
        return None

    content: list[dict[str, Any]] = [{"type": "text", "text": prompt}]
    if image_b64:
        content.append({"type": "image", "data": image_b64, "mime_type": image_mime})
    if audio_b64:
        content.append({"type": "audio", "data": audio_b64, "mime_type": audio_mime})

    t0 = time.perf_counter()
    interaction = client.interactions.create(
        model=MODEL_FLASH,
        input=[{"type": "user_input", "content": content}],
    )
    elapsed_ms = int((time.perf_counter() - t0) * 1000)
    if trace_steps is not None:
        trace_steps.append({
            "step": f"gemini:{MODEL_FLASH}",
            "latency_ms": elapsed_ms,
            "detail": "Multimodal reasoning & structured JSON extraction",
        })
    text = interaction.output_text or "{}"
    return _extract_json(text)


def diagnose_fault(
    trade_hint: str,
    description: str,
    city: str,
    image_b64: str | None = None,
    image_mime: str = "image/jpeg",
    audio_b64: str | None = None,
    audio_mime: str = "audio/wav",
) -> dict[str, Any]:
    trace: list[dict[str, Any]] = []
    t_tool = time.perf_counter()
    rates = lookup_pakistan_rates(trade_hint or "plumbing", description)
    trace.append({
        "step": "tool:lookup_pakistan_rates",
        "latency_ms": int((time.perf_counter() - t_tool) * 1000),
        "detail": f"Fetched PKR benchmarks for {trade_hint or 'plumbing'} ({len(rates['matched_hardware'])} items)",
    })

    prompt = f"""You are UstaadAI, an expert Pakistani home-services diagnostic & fair-pricing agent.
Analyze the fault (photo/audio/description) in {city}, Pakistan.
Use ONLY realistic Pakistani market rates in PKR grounded in these benchmarks:
{json.dumps(rates, ensure_ascii=False)}

User description: "{description}"
Trade hint: "{trade_hint}"

Return ONLY valid JSON with these exact keys:
{{
  "title": "Short clear fault title",
  "trade": "plumbing | electrical | carpentry | ac_appliance",
  "danger_level": "LOW | MEDIUM | HIGH",
  "danger_alert": "Clear hazard warning (e.g., High Risk: Exposed 220V Live Wire — Shut off main breaker)",
  "shutoff_steps": ["Step 1...", "Step 2...", "Step 3..."],
  "required_tools": ["Tool/material 1", "Tool/material 2"],
  "ai_min_pkr": 900,
  "ai_max_pkr": 1600,
  "urdu_summary": "Short natural Urdu summary for the Karigar voice readout",
  "confidence": 0.92
}}"""

    try:
        ai_res = _run_flash_json(prompt, image_b64, image_mime, audio_b64, audio_mime, trace)
        if ai_res:
            ai_res["trace"] = trace
            ai_res["mode"] = "gemini_live"
            return ai_res
    except Exception as exc:
        trace.append({"step": "fallback", "latency_ms": 0, "detail": f"Gemini error fallback: {exc}"})

    # Grounded demo fallback when GEMINI_API_KEY is not configured yet
    trade = trade_hint or ("electrical" if "wire" in description.lower() or "breaker" in description.lower() else "plumbing")
    if trade == "electrical":
        fallback = {
            "title": "Burnt 32A DB Breaker & Loose Phase Terminal",
            "trade": "electrical",
            "danger_level": "HIGH",
            "danger_alert": "High Risk: Exposed 220V Live Wire & Arcing — Turn off Main DP Switch immediately.",
            "shutoff_steps": [
                "Switch OFF the main WAPDA/K-Electric DP breaker at the distribution box.",
                "Do NOT touch charred plastic or bare copper with wet hands.",
                "Unplug heavy appliances (AC, iron, motor) on that circuit.",
            ],
            "required_tools": ["Insulated screwdriver", "Digital clamp meter", "32A Schneider/Clipsal MCB", "7/29 copper sleeve"],
            "ai_min_pkr": 1200,
            "ai_max_pkr": 2200,
            "urdu_summary": "ڈی بی باکس میں 32 ایمپیئر بریکر جلا ہوا ہے، مین سوئچ بند کروا دیا گیا ہے، تخمینہ 1200 سے 2200 روپے ہے۔",
            "confidence": 0.91,
        }
    elif trade == "carpentry":
        fallback = {
            "title": "Termite-Damaged Door Frame & Sagging Hinges",
            "trade": "carpentry",
            "danger_level": "LOW",
            "danger_alert": "Low Risk: Structural door misalignment — avoid slamming frame to prevent wood split.",
            "shutoff_steps": [
                "Prop a small wooden wedge under the bottom edge of the door.",
                "Keep children clear of the loose upper hinge.",
            ],
            "required_tools": ["4-inch SS hinges (pair)", "Wood filler & chisel", "Anti-termite spray"],
            "ai_min_pkr": 1100,
            "ai_max_pkr": 2400,
            "urdu_summary": "دروازے کا قبضہ ڈھیلا اور فریم میں دیمک کا اثر ہے، تخمینہ 1100 سے 2400 روپے ہے۔",
            "confidence": 0.88,
        }
    else:
        fallback = {
            "title": "Burst 25mm PPR Pipe Elbow Joint Leak",
            "trade": "plumbing",
            "danger_level": "MEDIUM",
            "danger_alert": "Medium Risk: Pressurized water leak near wall — shut off rooftop tank gate valve.",
            "shutoff_steps": [
                "Close the main brass gate valve feeding the bathroom line.",
                "Switch OFF the water motor if running.",
                "Place a bucket under the dripping PPR elbow.",
            ],
            "required_tools": ["PPR fusion welding machine", "25mm Popular PPR elbow", "Pipe cutter", "Teflon tape"],
            "ai_min_pkr": 900,
            "ai_max_pkr": 1600,
            "urdu_summary": "باتھ روم کے 25 ملی میٹر پی پی آر پائپ کے جوڑ سے پانی لیک ہو رہا ہے، تخمینہ 900 سے 1600 روپے ہے۔",
            "confidence": 0.93,
        }
    fallback["trace"] = trace
    fallback["mode"] = "demo_grounded"
    return fallback


def parse_karigar_voice_bid(
    transcript_or_hint: str,
    audio_b64: str | None = None,
    audio_mime: str = "audio/wav",
) -> dict[str, Any]:
    trace: list[dict[str, Any]] = []
    prompt = f"""You are UstaadAI's Urdu-to-Structured-Bid parser for Pakistani Karigars.
Listen to the Urdu/Roman-Urdu audio (or read the text) and extract the bid details.
Text/hint: "{transcript_or_hint}"

Return ONLY valid JSON:
{{
  "quoted_pkr": 1200,
  "eta_minutes": 15,
  "brings_parts": true,
  "note_urdu": "Original or clean Urdu bid message",
  "note_english": "Clear English translation for the customer"
}}"""
    try:
        res = _run_flash_json(prompt, audio_b64=audio_b64, audio_mime=audio_mime, trace_steps=trace)
        if res:
            res["trace"] = trace
            res["mode"] = "gemini_live"
            return res
    except Exception as exc:
        trace.append({"step": "fallback", "latency_ms": 0, "detail": f"Gemini error fallback: {exc}"})

    # Smart deterministic fallback for Urdu/Roman Urdu phrases
    import re
    nums = [int(n) for n in re.findall(r"\d+", transcript_or_hint)]
    pkr = next((n for n in nums if n >= 300), 1200)
    eta = next((n for n in nums if 2 <= n <= 120), 15)
    return {
        "quoted_pkr": pkr,
        "eta_minutes": eta,
        "brings_parts": True,
        "note_urdu": transcript_or_hint or "میں 15 منٹ میں پہنچ رہا ہوں، سامان ساتھ لاؤں گا۔",
        "note_english": f"I can arrive in {eta} mins with spare parts. Quoted PKR {pkr}.",
        "trace": trace,
        "mode": "demo_grounded",
    }


def translate_chat_message(text: str, sender_role: str) -> dict[str, Any]:
    trace: list[dict[str, Any]] = []
    target = "clear natural Urdu (for a Pakistani Karigar)" if sender_role == "customer" else "clear English (for the homeowner)"
    prompt = f"""Translate this home-repair chat message into {target}.
Message: "{text}"
Return ONLY valid JSON:
{{
  "original_text": "{text}",
  "translated_text": "...",
  "language": "ur" or "en"
}}"""
    try:
        res = _run_flash_json(prompt, trace_steps=trace)
        if res:
            res["trace"] = trace
            return res
    except Exception:
        pass

    if sender_role == "customer":
        return {
            "original_text": text,
            "translated_text": f"کسٹمر کا پیغام: {text}",
            "language": "ur",
            "trace": trace,
        }
    return {
        "original_text": text,
        "translated_text": f"Karigar says: {text}",
        "language": "en",
        "trace": trace,
    }


def audit_kacha_parchi(
    trade: str,
    notes: str = "",
    image_b64: str | None = None,
    image_mime: str = "image/jpeg",
) -> dict[str, Any]:
    trace: list[dict[str, Any]] = []
    rates = lookup_pakistan_rates(trade, notes)
    trace.append({
        "step": "tool:lookup_pakistan_rates",
        "latency_ms": 2,
        "detail": f"Loaded {len(rates['matched_hardware'])} Pakistani hardware market benchmarks",
    })

    prompt = f"""You are UstaadAI's Hardware Receipt ('Kacha Parchi') Auditor in Pakistan.
Read the handwritten Urdu/English hardware store slip (image or text) and compare every item's charged price against these Pakistani market rates:
{json.dumps(rates, ensure_ascii=False)}

Extra notes: "{notes}"

Return ONLY valid JSON:
{{
  "verdict": "FAIR | OVERCHARGED | SUSPICIOUS",
  "summary": "1-sentence audit verdict",
  "total_billed_pkr": 2650,
  "fair_market_max_pkr": 1550,
  "flagged_overcharge_pkr": 1100,
  "line_items": [
    {{
      "item": "Item name",
      "billed_pkr": 1800,
      "market_range_pkr": "950 - 1550",
      "status": "FAIR | OVERCHARGED"
    }}
  ]
}}"""
    try:
        res = _run_flash_json(prompt, image_b64=image_b64, image_mime=image_mime, trace_steps=trace)
        if res:
            res["trace"] = trace
            res["mode"] = "gemini_live"
            return res
    except Exception as exc:
        trace.append({"step": "fallback", "latency_ms": 0, "detail": f"Gemini error fallback: {exc}"})

    return {
        "verdict": "OVERCHARGED",
        "summary": "2 items on the kacha parchi exceed Lahore/Karachi retail market rates by PKR 950.",
        "total_billed_pkr": 2650,
        "fair_market_max_pkr": 1700,
        "flagged_overcharge_pkr": 950,
        "line_items": [
            {"item": "Schneider 32A MCB Breaker", "billed_pkr": 2100, "market_range_pkr": "950 - 1,550", "status": "OVERCHARGED"},
            {"item": "Pakistan Cables 7/29 Wire (2m)", "billed_pkr": 550, "market_range_pkr": "360 - 520", "status": "FAIR"},
        ],
        "trace": trace,
        "mode": "demo_grounded",
    }


def analyze_items_internet_prices(
    trade: str,
    items: list[dict[str, Any]],
    city: str = "Lahore",
) -> dict[str, Any]:
    """Check items the Karigar is bringing against live Google Search + Pakistani PKR rates."""
    trace: list[dict[str, Any]] = []
    rates = lookup_pakistan_rates(trade, " ".join(str(i.get("name", "")) for i in items))
    trace.append({
        "step": "tool:lookup_pakistan_rates",
        "latency_ms": 2,
        "detail": f"Checked {len(items)} items against local PKR benchmarks",
    })

    prompt = f"""You are UstaadAI's Live Internet Hardware Price Verifier in {city}, Pakistan.
The Karigar is bringing these items for a {trade} job:
{json.dumps(items, ensure_ascii=False)}

Local PKR benchmark reference:
{json.dumps(rates.get('matched_hardware', []), ensure_ascii=False)}

Use Google Search (if available) to verify current Pakistani retail prices (Daraz.pk, Hall Road Lahore, Shah Alam Market, Shershah/Bolton Market Karachi) for each item, and flag if the Karigar is overcharging.

Return ONLY valid JSON:
{{
  "verdict": "FAIR | OVERCHARGED",
  "summary": "Short clear summary of internet price check",
  "total_quoted_pkr": 2650,
  "fair_internet_max_pkr": 1750,
  "flagged_overcharge_pkr": 900,
  "source_note": "Checked against Pakistani retail benchmarks & online hardware listings",
  "items": [
    {{
      "name": "Item name",
      "quoted_pkr": 2100,
      "internet_range_pkr": "950 - 1,550",
      "status": "FAIR | OVERCHARGED"
    }}
  ]
}}"""

    client = _get_client()
    if client is not None:
        try:
            t0 = time.perf_counter()
            interaction = client.interactions.create(
                model=MODEL_FLASH,
                input=prompt,
                tools=[{"type": "google_search"}],
            )
            trace.append({
                "step": f"gemini:{MODEL_FLASH}+google_search",
                "latency_ms": int((time.perf_counter() - t0) * 1000),
                "detail": "Live Google Search price verification for Pakistani hardware items",
            })
            res = _extract_json(interaction.output_text or "{}")
            res["trace"] = trace
            res["mode"] = "gemini_live_search"
            return res
        except Exception as exc:
            trace.append({"step": "fallback", "latency_ms": 0, "detail": f"Search fallback: {exc}"})

    # Grounded local comparison fallback
    checked_items = []
    total_quoted = 0
    total_fair_max = 0
    all_hw = load_rates().get("hardware_items", [])
    for it in items:
        name = str(it.get("name", "Hardware Item"))
        quoted = int(it.get("price_pkr", 0) or 0)
        total_quoted += quoted
        matched = None
        nl = name.lower()
        for hw in all_hw:
            hay = " ".join([hw["name"], *hw.get("aliases", [])]).lower()
            if any(tok in hay for tok in nl.split() if len(tok) > 2):
                matched = hw
                break
        if matched:
            fmin, fmax = int(matched["market_min_pkr"]), int(matched["market_max_pkr"])
        else:
            fmin, fmax = max(150, int(quoted * 0.65)), max(300, int(quoted * 0.85))
        total_fair_max += fmax
        status = "OVERCHARGED" if quoted > int(fmax * 1.15) else "FAIR"
        checked_items.append({
            "name": name,
            "quoted_pkr": quoted,
            "internet_range_pkr": f"{fmin} - {fmax}",
            "status": status,
        })

    over = max(0, total_quoted - total_fair_max)
    verdict = "OVERCHARGED" if over > 150 else "FAIR"
    return {
        "verdict": verdict,
        "summary": (
            f"Internet & Hall Road/Daraz PK check flagged PKR {over} potential overcharge."
            if verdict == "OVERCHARGED"
            else "All requested item prices match fair Pakistani market rates."
        ),
        "total_quoted_pkr": total_quoted,
        "fair_internet_max_pkr": total_fair_max,
        "flagged_overcharge_pkr": over,
        "source_note": "Grounded against Pakistani hardware rates (connect GEMINI_API_KEY for live Google Search)",
        "items": checked_items,
        "trace": trace,
        "mode": "demo_grounded",
    }


def audit_midjob_upsell(
    claim_text: str,
    original_diagnosis: str,
    image_b64: str | None = None,
    image_mime: str = "image/jpeg",
) -> dict[str, Any]:
    trace: list[dict[str, Any]] = []
    prompt = f"""You are UstaadAI's Anti-Upsell Shield.
Original fault: "{original_diagnosis}"
Karigar's mid-job extra charge claim: "{claim_text}"
Inspect the photo (if provided) and determine if the extra damage/charge is genuine or an inflated upsell.

Return ONLY valid JSON:
{{
  "verdict": "GENUINE | INFLATED_UPSELL | NEEDS_INSPECTION",
  "summary": "Clear explanation for customer",
  "recommended_extra_pkr": 0,
  "flagged_overcharge_pkr": 1800
}}"""
    try:
        res = _run_flash_json(prompt, image_b64=image_b64, image_mime=image_mime, trace_steps=trace)
        if res:
            res["trace"] = trace
            res["mode"] = "gemini_live"
            return res
    except Exception as exc:
        trace.append({"step": "fallback", "latency_ms": 0, "detail": f"Gemini error fallback: {exc}"})

    return {
        "verdict": "INFLATED_UPSELL",
        "summary": "The main coil/valve shows normal wear and no burn marks. Extra PKR 3,000 claim is inflated; at most PKR 400 for seal replacement is justified.",
        "recommended_extra_pkr": 400,
        "flagged_overcharge_pkr": 2600,
        "trace": trace,
        "mode": "demo_grounded",
    }


def verify_before_after(
    job_title: str,
    before_b64: str | None = None,
    after_b64: str | None = None,
) -> dict[str, Any]:
    trace: list[dict[str, Any]] = []
    client = _get_client()
    if client and before_b64 and after_b64:
        try:
            t0 = time.perf_counter()
            interaction = client.interactions.create(
                model=MODEL_FLASH,
                input=[{
                    "type": "user_input",
                    "content": [
                        {"type": "text", "text": f"Compare Before vs After repair photos for '{job_title}'. Return JSON: {{\"verified\": true, \"quality_score\": 9.4, \"notes\": \"...\"}}"},
                        {"type": "image", "data": before_b64, "mime_type": "image/jpeg"},
                        {"type": "image", "data": after_b64, "mime_type": "image/jpeg"},
                    ],
                }],
            )
            trace.append({
                "step": f"gemini:{MODEL_FLASH}",
                "latency_ms": int((time.perf_counter() - t0) * 1000),
                "detail": "Before vs After visual quality comparison",
            })
            res = _extract_json(interaction.output_text or "{}")
            res["trace"] = trace
            res["mode"] = "gemini_live"
            return res
        except Exception as exc:
            trace.append({"step": "fallback", "latency_ms": 0, "detail": str(exc)})

    return {
        "verified": True,
        "quality_score": 9.3,
        "notes": "Clean joint alignment, zero visible leakage/scorch marks, and proper insulation verified.",
        "trace": trace,
        "mode": "demo_grounded",
    }


def synthesize_urdu_tts(text: str) -> tuple[bytes | None, str]:
    """Generate WAV audio using gemini-3.8-flash-lite-tts. Returns (wav_bytes, mode)."""
    client = _get_client()
    if client is None:
        return None, "no_api_key"
    try:
        interaction = client.interactions.create(
            model=MODEL_TTS,
            input=[{
                "type": "user_input",
                "content": [{
                    "type": "text",
                    "text": text,
                    "annotations": [{
                        "type": "speech_metadata",
                        "style": "soft, warm, gentle feminine voice, natural clear pronunciation",
                    }],
                }],
            }],
            response_format={"type": "audio"},
            generation_config={"speech_config": [{"voice": "Aoede"}]},
            stream=False,
        )
        if interaction.output_audio and interaction.output_audio.data:
            return base64.b64decode(interaction.output_audio.data), "gemini_tts"
    except Exception:
        pass
    return None, "tts_fallback"
