"""App Store listing for SOS Light, version 1.33.9: English plus ten languages.

Written 2026-12-19 from measured App Store searches (US and each language's store):
the name and subtitle now carry the searches people make that SOS Light really answers
(emergency alarm, personal safety, fake call, siren, GPS), and the description names every
safety tool. Nothing promises that SOS Light alerts anyone by itself: it never does.
"Panic button" stays a keyword only, for the same reason.
The Survival Guide (with its first-aid steps) and jokes stay English; first aid is offered
only in the English listing, and each translation says the guide is English.
"Supporter" and "Yearly Supporter" stay English, as in the app. Links stay the English pages.

python3 -I listing_1_33_9.py check    -> Apple's length limits
python3 -I listing_1_33_9.py upload   -> app info (name, subtitle) and version 1.33.9 text
python3 -I listing_1_33_9.py verify   -> reads everything back and compares
"""
import os, sys

APP = "6504213303"
VERSION = "ee691d21-de7a-43e1-a958-12696ba29597"   # 1.33.9, prepare for submission
INFO = "3575808c-d6c3-4d14-99b4-456b8646c2e4"      # app info being prepared
PRIVACY = "https://gogoodmood.com/apps/en/sos-light/privacy/"
TERMS = "https://gogoodmood.com/apps/en/sos-light/terms/"
SUPPORT = "https://gogoodmood.com/apps/en/sos-light/"
LIMITS = dict(name=30, subtitle=30, keywords=100, promotionalText=170, description=4000, whatsNew=4000)
VERSION_KEYS = ("description", "keywords", "promotionalText", "whatsNew")

L = {}

L["en-US"] = dict(
name="SOS Light: Emergency Alarm",
subtitle="Personal Safety & Fake Call",
keywords="panic,button,gps,coordinates,compass,offline,survival,guide,first,aid,siren,medical,id,travel,hiking",
promotionalText="One tap for SOS. A loud alarm, a fake call, your GPS position for rescuers and an offline first-aid guide. Every safety feature is free. No account, no ads.",
whatsNew="""Thank you for keeping SOS Light with you. Everything works as before.

Tools you may have missed:
• Safety Tools: a Loud Alarm, a Fake Call and a Quick Check-In for when you feel unsafe
• For Responders: your medical info, shown large to hand to a paramedic
• Tell Rescuers: your GPS coordinates in huge type, even with no signal
• Start SOS from Siri, Shortcuts, Control Center or the Action button""",
description="""SOS Light puts your safety tools in one rugged little device on your phone: a one-tap SOS signal, a loud alarm, a fake call to step away, your GPS position for rescuers, and an offline survival and first-aid guide. Every safety feature is free.

SOS IN ONE TAP
Flash the international SOS signal with the torch, the screen and a whistle tone. Call your local emergency number, or send your location to someone you trust. Start SOS from Siri, Shortcuts, Control Center or the Action button (iPhone 15 Pro and later) without hunting for the app.

WHEN YOU FEEL UNSAFE
• Loud Alarm: a siren at full volume to draw attention.
• Fake Call: your phone rings after a short wait, giving you a reason to step away. Nobody is actually called.
• Quick Check-In: text someone that you'll message them within 15 to 60 minutes, and SOS Light reminds you when the time is up.

TELL RESCUERS WHERE YOU ARE
Your GPS coordinates in huge type, shown three ways, to read out to an emergency operator. GPS works with no mobile signal or data. The SOS Log saves what happens with time, place and battery, ready to share.

FIND YOUR WAY BACK, OFFLINE
A clear compass, your exact position, and a trail that guides you back to where you started.

FOR RESPONDERS
Your blood type, allergies, medicines, conditions and who to contact, shown large to hand to a paramedic. It stays on your iPhone.

READY FOR TRAVEL
Help Cards with key phrases in several local languages, Where I'm Staying to show a taxi driver, Trip Numbers for your embassy, insurer and bank, and Find Nearby for the closest hospital, pharmacy, police station or embassy in Apple Maps or Google Maps. Trip plans and a travel checklist help you prepare.

OFFLINE SURVIVAL AND FIRST-AID GUIDE
Short, clear steps for being lost, bleeding, burns, CPR, hypothermia, earthquakes, floods, fire and more, based on widely published public guidance.

STAY CALM WHILE YOU WAIT
Guided breathing, reminders to signal in short rounds to save battery, and a little humour.

PRIVATE BY DESIGN
No account. No ads. No tracking. Everything stays on your device. SOS Light never contacts anyone by itself: your location is shared only when you choose.

SUPPORT SOS LIGHT (OPTIONAL)
If SOS Light helps you, you can support it with a one-time tip or a Yearly Supporter subscription. Supporters get thank-you extras such as alternative app icons, extra breathing patterns, and unlimited jokes and riddles. Supporting never changes any safety feature.

Yearly Supporter is an auto-renewing subscription. Payment is charged to your App Store account when you confirm the purchase. It renews automatically unless cancelled at least 24 hours before the end of the current period, and your account is charged for renewal within 24 hours before the period ends. You can manage or cancel it anytime in your App Store account settings. Tips are one-time payments and do not renew.

SOS Light is not a substitute for official emergency services. In an emergency, contact your local emergency number whenever you can.

Terms of Use: {T}
Privacy Policy: {P}""")
