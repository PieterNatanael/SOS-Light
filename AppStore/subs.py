"""SOS Light's subscription in App Store Connect: renamed from "Full Version" to
"Yearly Supporter" (as the app calls it) on 2026-12-15, in English plus ten languages.
The product id com.soslight.fullversion stays: Apple does not allow changing it.

python3 -I subs.py check | upload | verify
"""
import os, sys

GROUP, SUB = "21679066", "6745314192"
NAME = "Yearly Supporter"          # stays English in every language, as in the app
GROUP_NAME = "SOS Light Supporter"
REF_SUB, REF_GROUP = "SOS Light Yearly Supporter", "Supporters"   # internal names
REVIEW_NOTE = """Yearly Supporter (product id com.soslight.fullversion) is an optional yearly auto-renewing subscription that unlocks thank-you extras only: alternative app icon colours, extra breathing patterns in SOS Relax, and unlimited jokes and riddles (free users get 3 a day).
Every safety and emergency feature of SOS Light stays free and fully available to all users, with or without the subscription."""
DESC = {
    "en-US": "Thank-you extras. Every safety feature stays free.",
    "es-MX": "Extras de agradecimiento. La seguridad sigue gratis.",
    "fr-FR": "Extras en remerciement. La sécurité reste gratuite.",
    "de-DE": "Extras als Dankeschön. Sicherheit bleibt kostenlos.",
    "pt-BR": "Extras de agradecimento. A segurança segue grátis.",
    "ja": "お礼の特典つき。安全機能はずっと無料です。",
    "ko": "감사 혜택 제공. 안전 기능은 계속 무료입니다.",
    "zh-Hans": "感谢小礼物。所有安全功能始终免费。",
    "it": "Extra di ringraziamento. La sicurezza resta gratuita.",
    "nl-NL": "Extraatjes als bedankje. Veiligheid blijft gratis.",
    "id": "Bonus terima kasih. Fitur keselamatan tetap gratis.",
}
mode = sys.argv[1] if len(sys.argv) > 1 else "check"
if mode == "check":
    for loc, d in DESC.items(): print(f"{loc:8}", len(d), "OK" if len(d) <= 55 else "TOO LONG")
    sys.exit(0)

sys.path.insert(0, os.path.expanduser("~/.appstoreconnect/tools")); import asc
# A live entry has an editable draft copy beside it; prefer the draft.
order = lambda x: x["attributes"].get("state") in ("APPROVED", "ACTIVE")
subs = {x["attributes"]["locale"]: x for x in sorted(asc.get(f"/v1/subscriptions/{SUB}/subscriptionLocalizations?limit=50")["data"], key=order, reverse=True)}
grps = {x["attributes"]["locale"]: x for x in sorted(asc.get(f"/v1/subscriptionGroups/{GROUP}/subscriptionGroupLocalizations?limit=50")["data"], key=order, reverse=True)}

if mode == "upload":
    asc.call("PATCH", f"/v1/subscriptions/{SUB}", {"data": {"type": "subscriptions", "id": SUB,
             "attributes": {"name": REF_SUB, "reviewNote": REVIEW_NOTE}}})
    asc.call("PATCH", f"/v1/subscriptionGroups/{GROUP}", {"data": {"type": "subscriptionGroups", "id": GROUP,
             "attributes": {"referenceName": REF_GROUP}}})
    print("internal names and review note set")
    for loc, desc in DESC.items():
        live = lambda x: x["attributes"].get("state") in ("APPROVED", "ACTIVE")   # Apple blocks API edits; change on the website
        if loc in subs and live(subs[loc]):
            print(loc, "subscription text is live: change it on the App Store Connect website")
        elif loc in subs:
            asc.call("PATCH", f"/v1/subscriptionLocalizations/{subs[loc]['id']}", {"data": {"type": "subscriptionLocalizations",
                     "id": subs[loc]["id"], "attributes": {"name": NAME, "description": desc}}})
        else:
            asc.call("POST", "/v1/subscriptionLocalizations", {"data": {"type": "subscriptionLocalizations",
                     "attributes": {"locale": loc, "name": NAME, "description": desc},
                     "relationships": {"subscription": {"data": {"type": "subscriptions", "id": SUB}}}}})
        if loc in grps and live(grps[loc]):
            print(loc, "group name is live: change it on the App Store Connect website")
        elif loc in grps:
            asc.call("PATCH", f"/v1/subscriptionGroupLocalizations/{grps[loc]['id']}", {"data": {"type": "subscriptionGroupLocalizations",
                     "id": grps[loc]["id"], "attributes": {"name": GROUP_NAME}}})
        else:
            asc.call("POST", "/v1/subscriptionGroupLocalizations", {"data": {"type": "subscriptionGroupLocalizations",
                     "attributes": {"locale": loc, "name": GROUP_NAME},
                     "relationships": {"subscriptionGroup": {"data": {"type": "subscriptionGroups", "id": GROUP}}}}})
        print(loc, "set")

elif mode == "verify":
    s = asc.get(f"/v1/subscriptions/{SUB}")["data"]["attributes"]
    g = asc.get(f"/v1/subscriptionGroups/{GROUP}")["data"]["attributes"]
    print("internal:", s["name"], "|", g["referenceName"], "| review note ok:", s["reviewNote"] == REVIEW_NOTE, "| state:", s["state"])
    for loc, desc in DESC.items():
        a, b = subs.get(loc, {}).get("attributes", {}), grps.get(loc, {}).get("attributes", {})
        ok = a.get("name") == NAME and a.get("description") == desc and b.get("name") == GROUP_NAME
        print(f"{loc:8}", "OK" if ok else "MISMATCH", "|", a.get("state"), "|", b.get("state"))
