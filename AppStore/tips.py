"""SOS Light's three tips (consumable in-app purchases) in ten more languages.
Names stay English, as in the app; descriptions are translated (55 characters max).
Usage: python3 -I tips.py check | upload | verify
"""
import sys, os
sys.path.insert(0, os.path.expanduser("~/.appstoreconnect/tools")); import asc

TIPS = {"6841843510": "Spark", "6841845749": "Lantern", "6841846433": "Lighthouse"}
D = {
 "es-MX":  {"Spark": "Una chispa de gracias que mantiene SOS Light gratis.",
            "Lantern": "Una linterna de gracias que mantiene SOS Light gratis.",
            "Lighthouse": "Un faro de gracias que mantiene SOS Light gratis."},
 "fr-FR":  {"Spark": "Une étincelle de merci pour garder SOS Light gratuit.",
            "Lantern": "Une lanterne de merci pour garder SOS Light gratuit.",
            "Lighthouse": "Un phare de merci pour garder SOS Light gratuit."},
 "de-DE":  {"Spark": "Ein Funke Dank, der SOS Light kostenlos hält.",
            "Lantern": "Eine Laterne Dank, die SOS Light kostenlos hält.",
            "Lighthouse": "Ein Leuchtturm Dank, der SOS Light kostenlos hält."},
 "pt-BR":  {"Spark": "Uma faísca de gratidão que mantém o SOS Light grátis.",
            "Lantern": "Uma lanterna de gratidão que mantém o SOS Light grátis.",
            "Lighthouse": "Um farol de gratidão que mantém o SOS Light grátis."},
 "ja":     {"Spark": "SOS Lightを無料で続けるための、小さな感謝の火花。",
            "Lantern": "SOS Lightを無料で続けるための、感謝のランタン。",
            "Lighthouse": "SOS Lightを無料で続けるための、大きな感謝の灯台。"},
 "ko":     {"Spark": "SOS Light를 무료로 지켜 주는 작은 감사의 불꽃.",
            "Lantern": "SOS Light를 무료로 지켜 주는 감사의 랜턴.",
            "Lighthouse": "SOS Light를 무료로 지켜 주는 큰 감사의 등대."},
 "zh-Hans":{"Spark": "一点感谢的火花，让 SOS Light 保持免费。",
            "Lantern": "一盏感谢的提灯，让 SOS Light 保持免费。",
            "Lighthouse": "一座感谢的灯塔，让 SOS Light 保持免费。"},
 "it":     {"Spark": "Una scintilla di grazie che mantiene SOS Light gratis.",
            "Lantern": "Una lanterna di grazie che mantiene SOS Light gratis.",
            "Lighthouse": "Un faro di grazie che mantiene SOS Light gratis."},
 "nl-NL":  {"Spark": "Een vonkje dank dat SOS Light gratis houdt.",
            "Lantern": "Een lantaarn vol dank die SOS Light gratis houdt.",
            "Lighthouse": "Een vuurtoren vol dank die SOS Light gratis houdt."},
 "id":     {"Spark": "Percikan terima kasih agar SOS Light tetap gratis.",
            "Lantern": "Lentera terima kasih agar SOS Light tetap gratis.",
            "Lighthouse": "Mercusuar terima kasih agar SOS Light tetap gratis."},
}
mode = sys.argv[1] if len(sys.argv) > 1 else "check"
if mode == "check":
    for loc, t in D.items():
        print(f"{loc:8}", " ".join(f"{n}:{len(t[n])}" + ("!" if len(t[n]) > 55 else "") for n in t))
    sys.exit()
for iap, name in TIPS.items():
    have = {x["attributes"]["locale"]: x for x in asc.get(f"/v2/inAppPurchases/{iap}/inAppPurchaseLocalizations?limit=50")["data"]}
    for loc, t in D.items():
        if mode == "upload":
            attrs = {"name": name, "description": t[name]}
            if loc in have:
                if have[loc]["attributes"].get("description") != t[name]:
                    asc.call("PATCH", f"/v1/inAppPurchaseLocalizations/{have[loc]['id']}", {"data": {"type": "inAppPurchaseLocalizations", "id": have[loc]["id"], "attributes": attrs}})
            else:
                asc.call("POST", "/v1/inAppPurchaseLocalizations", {"data": {"type": "inAppPurchaseLocalizations",
                         "attributes": {"locale": loc, **attrs},
                         "relationships": {"inAppPurchaseV2": {"data": {"type": "inAppPurchases", "id": iap}}}}})
        else:
            a = have.get(loc, {}).get("attributes", {})
            ok = a.get("name") == name and a.get("description") == t[name]
            print(f"{name:10} {loc:8}", "OK" if ok else "MISMATCH", "|", a.get("state"))
    if mode == "upload": print(name, "done")
