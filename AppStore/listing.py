"""App Store listing for SOS Light, version 1.33.8: English plus ten languages.

Written 2026-12-15. The description is kept short on purpose: it names benefits, not how
each feature works. The app's screens are translated; the Survival Guide and jokes stay English, and each translation says so.
"Supporter" and "Yearly Supporter" stay English, as in the app. Links stay the English pages.

python3 -I listing.py check    -> Apple's length limits
python3 -I listing.py upload   -> app info (name, subtitle) and version 1.33.8 text
python3 -I listing.py verify   -> reads everything back and compares
"""
import os, sys

APP = "6504213303"
VERSION = "d57fb56b-c95a-45f2-9331-5bcd9caa4854"   # 1.33.8, prepare for submission
INFO = "34d4d498-c52b-4fef-8b04-a6d5ebb37393"      # app info being prepared
PRIVACY = "https://gogoodmood.com/apps/en/sos-light/privacy/"
TERMS = "https://gogoodmood.com/apps/en/sos-light/terms/"
SUPPORT = "https://github.com/PieterNatanael/SOS-Light"
LIMITS = dict(name=30, subtitle=30, keywords=100, promotionalText=170, description=4000, whatsNew=4000)
VERSION_KEYS = ("description", "keywords", "promotionalText", "whatsNew")

L = {}

L["en-US"] = dict(
name=None, subtitle=None, keywords=None,   # English name, subtitle and keywords stay as they are
promotionalText="Every safety feature is free, forever. Signal SOS in one tap, find your way back offline, and stay calm while you wait, in one rugged little device on your phone.",
whatsNew="""SOS Light has a whole new look: a rugged little device with keys you can feel.
• Meet the tuxedo cat, our new app icon and calm companion
• Three new free looks: Steel, Coyote and Glacier
• A clearer way to start your trail on the Location tab
• SOS sound is now on by default, and you can still switch it off
• Roomier layouts on iPad and iPhone Duo
• Long jokes and riddles now scroll, so you never miss the punchline""",
description="""SOS Light is your calm safety companion for hiking, camping, travel and everyday life. When something goes wrong, everything you need is one tap away, and every safety feature is free, for everyone, forever.

SIGNAL FOR HELP IN ONE TAP
Flash the international SOS signal with light and sound, reach your local emergency number, and send your location to someone you trust. Built to keep signalling as long as your battery can.

FIND YOUR WAY BACK, EVEN OFFLINE
A clear compass, your exact position, and a trail that guides you back to where you started, with no internet needed.

KEEP A RECORD
Log what happens as it happens. Time, place and battery are saved for you, ready to share with rescuers.

BE READY BEFORE YOU GO
Trip plans, an offline survival guide and a travel checklist help you prepare, and reminders help you keep going while you wait.

STAY CALM WHILE YOU WAIT
Guided breathing, simple next steps, and a little humour to steady your mind.

PRIVATE BY DESIGN
No account. No ads. No tracking. Everything stays on your device, and your location is only shared when you choose.

SUPPORT SOS LIGHT (OPTIONAL)
SOS Light is free to use. If it helps you, you can support it with a one-time tip or a Yearly Supporter subscription. Supporters get thank-you extras such as alternative app icons, extra breathing patterns, and unlimited jokes and riddles. Supporting never changes any safety feature.

Yearly Supporter is an auto-renewing subscription. Payment is charged to your App Store account when you confirm the purchase. It renews automatically unless cancelled at least 24 hours before the end of the current period, and your account is charged for renewal within 24 hours before the period ends. You can manage or cancel it anytime in your App Store account settings. Tips are one-time payments and do not renew.

SOS Light is not a substitute for official emergency services. In an emergency, contact your local emergency number whenever you can.

Terms of Use: {T}
Privacy Policy: {P}""")

L["es-MX"] = dict(
name="SOS Light: Emergencias", subtitle="Seguro, tranquilo y preparado",
keywords="sos,señal,luz,linterna,brújula,supervivencia,senderismo,campamento,viaje,seguridad,rescate,offline",
promotionalText="Todas las funciones de seguridad son gratis, para siempre. Pide ayuda con un toque, regresa por tu camino sin conexión y mantén la calma mientras esperas.",
whatsNew="""SOS Light tiene un aspecto completamente nuevo: un pequeño dispositivo resistente con botones que se sienten.
• Conoce al gato esmoquin, nuestro nuevo ícono y compañero tranquilo
• Tres nuevos estilos gratis: Steel, Coyote y Glacier
• Una forma más clara de iniciar tu recorrido en la pestaña Ubicación
• El sonido de SOS ahora viene activado, y puedes apagarlo cuando quieras
• Diseños más amplios en iPad y iPhone Duo
• Los chistes y acertijos largos ahora se desplazan, para que no te pierdas el final""",
description="""SOS Light es tu compañero de seguridad para senderismo, campamentos, viajes y el día a día. Cuando algo sale mal, todo lo que necesitas está a un toque, y todas las funciones de seguridad son gratis, para todos y para siempre.

PIDE AYUDA CON UN TOQUE
Emite la señal SOS internacional con luz y sonido, llama a tu número local de emergencias y envía tu ubicación a alguien de confianza. Hecho para seguir enviando la señal mientras dure tu batería.

ENCUENTRA EL CAMINO DE REGRESO, INCLUSO SIN CONEXIÓN
Una brújula clara, tu posición exacta y un recorrido que te guía de vuelta al punto de partida, sin necesidad de internet.

LLEVA UN REGISTRO
Anota lo que pasa en el momento. La hora, el lugar y la batería se guardan solos, listos para compartir con los rescatistas.

PREPÁRATE ANTES DE SALIR
Planes de viaje, una guía de supervivencia sin conexión y una lista para viajar te ayudan a prepararte, y los recordatorios te ayudan a seguir mientras esperas.

MANTÉN LA CALMA MIENTRAS ESPERAS
Respiración guiada, pasos sencillos a seguir y un poco de humor para calmar la mente.

PRIVADA POR DISEÑO
Sin cuenta. Sin anuncios. Sin rastreo. Todo se queda en tu dispositivo, y tu ubicación solo se comparte cuando tú decides.

La app está en español. La guía de supervivencia y los chistes siguen en inglés.

APOYA SOS LIGHT (OPCIONAL)
SOS Light es gratis. Si te ayuda, puedes apoyarla con una propina única o con la suscripción Yearly Supporter. Los Supporters reciben extras de agradecimiento, como íconos alternativos para la app, más patrones de respiración y chistes y acertijos ilimitados. Apoyar nunca cambia ninguna función de seguridad.

Yearly Supporter es una suscripción de renovación automática. El pago se carga a tu cuenta del App Store al confirmar la compra. Se renueva automáticamente a menos que la canceles al menos 24 horas antes de que termine el periodo actual, y el cargo de renovación se hace dentro de las 24 horas previas al final del periodo. Puedes administrarla o cancelarla en cualquier momento en la configuración de tu cuenta del App Store. Las propinas son pagos únicos y no se renuevan.

SOS Light no sustituye a los servicios de emergencia oficiales. En una emergencia, contacta a tu número local de emergencias siempre que puedas.

Términos de uso: {T}
Política de privacidad: {P}""")

L["fr-FR"] = dict(
name="SOS Light : Urgence", subtitle="En sécurité, calme et prêt",
keywords="sos,signal,lampe,torche,boussole,survie,randonnée,camping,voyage,sécurité,secours,hors ligne",
promotionalText="Toutes les fonctions de sécurité sont gratuites, pour toujours. Le signal SOS en un geste, le chemin du retour même hors ligne, et du calme pendant l'attente.",
whatsNew="""SOS Light change complètement de look : un petit appareil robuste, avec des touches qu'on sent sous les doigts.
• Voici le chat en smoking, notre nouvelle icône et compagnon tout en calme
• Trois nouveaux looks gratuits : Steel, Coyote et Glacier
• Un démarrage plus clair du tracé dans l'onglet Position
• Le son SOS est maintenant activé par défaut, et vous pouvez toujours le couper
• Des mises en page plus spacieuses sur iPad et iPhone Duo
• Les longues blagues et devinettes défilent désormais, pour ne jamais rater la chute""",
description="""SOS Light est votre compagnon de sécurité pour la randonnée, le camping, les voyages et la vie de tous les jours. Quand quelque chose tourne mal, tout ce qu'il vous faut est à portée d'un geste, et toutes les fonctions de sécurité sont gratuites, pour tout le monde, pour toujours.

DEMANDEZ DE L'AIDE EN UN GESTE
Émettez le signal SOS international avec la lumière et le son, appelez votre numéro d'urgence local et envoyez votre position à une personne de confiance. Conçu pour continuer à signaler aussi longtemps que votre batterie le permet.

RETROUVEZ VOTRE CHEMIN, MÊME HORS LIGNE
Une boussole claire, votre position exacte et un tracé qui vous ramène à votre point de départ, sans connexion Internet.

GARDEZ UNE TRACE
Notez ce qui se passe, au moment où ça se passe. L'heure, le lieu et la batterie sont enregistrés pour vous, prêts à être partagés avec les secours.

SOYEZ PRÊT AVANT DE PARTIR
Des plans de sortie, un guide de survie hors ligne et une liste de voyage vous aident à vous préparer, et des rappels vous aident à tenir pendant l'attente.

RESTEZ CALME PENDANT L'ATTENTE
Une respiration guidée, des étapes simples et un peu d'humour pour apaiser l'esprit.

CONFIDENTIEL PAR CONCEPTION
Pas de compte. Pas de publicité. Pas de pistage. Tout reste sur votre appareil, et votre position n'est partagée que lorsque vous le décidez.

L'app est en français. Le guide de survie et les blagues restent en anglais.

SOUTENIR SOS LIGHT (FACULTATIF)
SOS Light est gratuit. S'il vous aide, vous pouvez le soutenir par un pourboire unique ou par l'abonnement Yearly Supporter. Les Supporters reçoivent des extras en remerciement, comme des icônes d'app alternatives, d'autres exercices de respiration et des blagues et devinettes illimitées. Le soutien ne change jamais aucune fonction de sécurité.

Yearly Supporter est un abonnement à renouvellement automatique. Le paiement est débité de votre compte App Store lorsque vous confirmez l'achat. Il se renouvelle automatiquement sauf s'il est annulé au moins 24 heures avant la fin de la période en cours, et le renouvellement est débité dans les 24 heures précédant la fin de la période. Vous pouvez le gérer ou l'annuler à tout moment dans les réglages de votre compte App Store. Les pourboires sont des paiements uniques et ne se renouvellent pas.

SOS Light ne remplace pas les services d'urgence officiels. En cas d'urgence, contactez votre numéro d'urgence local dès que possible.

Conditions d'utilisation : {T}
Politique de confidentialité : {P}""")

L["de-DE"] = dict(
name="SOS Light: Notfall", subtitle="Sicher, ruhig und bereit",
keywords="sos,signal,taschenlampe,kompass,überleben,wandern,camping,reisen,sicherheit,rettung,offline",
promotionalText="Alle Sicherheitsfunktionen sind kostenlos, für immer. SOS mit einem Tipp, der Weg zurück auch offline und Ruhe, während du wartest.",
whatsNew="""SOS Light hat einen ganz neuen Look: ein robustes kleines Gerät mit Tasten, die man spürt.
• Das ist die Smoking-Katze, unser neues App-Icon und ruhiger Begleiter
• Drei neue kostenlose Looks: Steel, Coyote und Glacier
• Die Spur im Tab Standort lässt sich jetzt klarer starten
• Der SOS-Ton ist jetzt standardmäßig an, und du kannst ihn jederzeit ausschalten
• Mehr Platz auf dem iPad und dem iPhone Duo
• Lange Witze und Rätsel lassen sich jetzt scrollen, damit du keine Pointe verpasst""",
description="""SOS Light ist dein Sicherheitsbegleiter fürs Wandern, Campen, Reisen und den Alltag. Wenn etwas schiefgeht, ist alles Wichtige nur einen Tipp entfernt, und alle Sicherheitsfunktionen sind kostenlos, für alle, für immer.

MIT EINEM TIPP UM HILFE RUFEN
Sende das internationale SOS-Signal mit Licht und Ton, ruf deine örtliche Notrufnummer an und schick deinen Standort an jemanden, dem du vertraust. Gemacht, um so lange zu signalisieren, wie dein Akku reicht.

DEN WEG ZURÜCK FINDEN, AUCH OFFLINE
Ein klarer Kompass, deine genaue Position und eine Spur, die dich zurück zum Ausgangspunkt führt, ganz ohne Internet.

FESTHALTEN, WAS PASSIERT
Notiere, was passiert, sobald es passiert. Zeit, Ort und Akkustand werden automatisch gespeichert, bereit zum Teilen mit Rettungskräften.

VOR DEM AUFBRUCH VORBEREITET
Tourenpläne, ein Offline-Überlebensratgeber und eine Reise-Checkliste helfen bei der Vorbereitung, und Erinnerungen helfen dir durchzuhalten, während du wartest.

RUHIG BLEIBEN BEIM WARTEN
Geführtes Atmen, einfache nächste Schritte und ein bisschen Humor für einen klaren Kopf.

PRIVAT VON GRUND AUF
Kein Konto. Keine Werbung. Kein Tracking. Alles bleibt auf deinem Gerät, und dein Standort wird nur geteilt, wenn du es willst.

Die App ist auf Deutsch. Der Survival-Guide und die Witze sind noch auf Englisch.

SOS LIGHT UNTERSTÜTZEN (OPTIONAL)
SOS Light ist kostenlos. Wenn es dir hilft, kannst du es mit einem einmaligen Trinkgeld oder dem Abo Yearly Supporter unterstützen. Supporter bekommen kleine Extras als Dankeschön, zum Beispiel alternative App-Icons, weitere Atemmuster und unbegrenzt Witze und Rätsel. Unterstützung ändert nie eine Sicherheitsfunktion.

Yearly Supporter ist ein Abonnement mit automatischer Verlängerung. Die Zahlung wird bei Bestätigung des Kaufs über deinen App Store-Account abgerechnet. Es verlängert sich automatisch, wenn es nicht mindestens 24 Stunden vor Ende des aktuellen Zeitraums gekündigt wird, und die Verlängerung wird innerhalb von 24 Stunden vor Ende des Zeitraums berechnet. Du kannst es jederzeit in den Einstellungen deines App Store-Accounts verwalten oder kündigen. Trinkgelder sind einmalige Zahlungen und verlängern sich nicht.

SOS Light ersetzt keine offiziellen Notdienste. Wähle im Notfall wann immer möglich deine örtliche Notrufnummer.

Nutzungsbedingungen: {T}
Datenschutzerklärung: {P}""")

L["pt-BR"] = dict(
name="SOS Light: Emergência", subtitle="Seguro, calmo e preparado",
keywords="sos,sinal,lanterna,bússola,sobrevivência,trilha,acampamento,viagem,segurança,resgate,offline",
promotionalText="Todos os recursos de segurança são grátis, para sempre. Peça ajuda com um toque, encontre o caminho de volta offline e fique calmo enquanto espera.",
whatsNew="""O SOS Light ganhou um visual totalmente novo: um pequeno aparelho resistente, com teclas que dá para sentir.
• Conheça o gato de smoking, nosso novo ícone e companheiro tranquilo
• Três novos visuais grátis: Steel, Coyote e Glacier
• Um jeito mais claro de iniciar sua trilha na aba Localização
• O som do SOS agora vem ligado, e você pode desligá-lo quando quiser
• Layouts mais espaçosos no iPad e no iPhone Duo
• Piadas e charadas longas agora rolam na tela, para você nunca perder o final""",
description="""O SOS Light é seu companheiro de segurança para trilhas, acampamentos, viagens e o dia a dia. Quando algo dá errado, tudo o que você precisa está a um toque, e todos os recursos de segurança são grátis, para todos, para sempre.

PEÇA AJUDA COM UM TOQUE
Emita o sinal SOS internacional com luz e som, ligue para o número de emergência local e envie sua localização para alguém de confiança. Feito para continuar sinalizando enquanto sua bateria aguentar.

ENCONTRE O CAMINHO DE VOLTA, MESMO OFFLINE
Uma bússola clara, sua posição exata e uma trilha que leva você de volta ao ponto de partida, sem precisar de internet.

REGISTRE O QUE ACONTECE
Anote o que acontece na hora. Horário, local e bateria são salvos para você, prontos para compartilhar com as equipes de resgate.

ESTEJA PRONTO ANTES DE SAIR
Planos de viagem, um guia de sobrevivência offline e uma lista de viagem ajudam você a se preparar, e os lembretes ajudam você a continuar enquanto espera.

FIQUE CALMO ENQUANTO ESPERA
Respiração guiada, próximos passos simples e um pouco de humor para acalmar a mente.

PRIVADO DESDE A CONCEPÇÃO
Sem conta. Sem anúncios. Sem rastreamento. Tudo fica no seu aparelho, e sua localização só é compartilhada quando você decide.

O app está em português. O guia de sobrevivência e as piadas continuam em inglês.

APOIE O SOS LIGHT (OPCIONAL)
O SOS Light é grátis. Se ele ajuda você, você pode apoiá-lo com uma gorjeta única ou com a assinatura Yearly Supporter. Supporters recebem extras de agradecimento, como ícones alternativos do app, mais padrões de respiração e piadas e charadas ilimitadas. Apoiar nunca muda nenhum recurso de segurança.

Yearly Supporter é uma assinatura com renovação automática. O pagamento é cobrado na sua conta da App Store quando você confirma a compra. Ela é renovada automaticamente, a menos que seja cancelada pelo menos 24 horas antes do fim do período atual, e a renovação é cobrada nas 24 horas anteriores ao fim do período. Você pode gerenciar ou cancelar a qualquer momento nos ajustes da sua conta da App Store. Gorjetas são pagamentos únicos e não são renovadas.

O SOS Light não substitui os serviços de emergência oficiais. Em uma emergência, entre em contato com o número de emergência local sempre que puder.

Termos de Uso: {T}
Política de Privacidade: {P}""")

L["ja"] = dict(
name="SOS Light: 緊急用ライト", subtitle="安全に、落ち着いて、備えよう",
keywords="SOS,ライト,懐中電灯,コンパス,防災,避難,遭難,登山,キャンプ,旅行,安全,オフライン",
promotionalText="安全機能はすべてずっと無料。ワンタップでSOS、オフラインでも帰り道がわかり、待つ間も落ち着いていられます。",
whatsNew="""SOS Lightのデザインが一新されました。手ざわりを感じるボタンを備えた、頑丈な小さなデバイスです。
• 新しいアプリアイコン、落ち着いたタキシード猫が仲間入り
• 無料の新しいルック3種：Steel、Coyote、Glacier
• 位置タブで軌跡の記録をもっとわかりやすく開始
• SOSの音が最初からオンに（いつでもオフにできます）
• iPadとiPhone Duoでゆったり表示
• 長いジョークやなぞなぞはスクロールでき、オチを見逃しません""",
description="""SOS Lightは、ハイキング、キャンプ、旅行、そして毎日の暮らしのための安全アプリです。困ったときに必要なものはワンタップで使え、安全機能はすべて、誰でも、ずっと無料です。

ワンタップで助けを呼ぶ
光と音で国際SOS信号を発信し、地域の緊急通報番号に電話し、信頼できる人に現在地を送れます。バッテリーが続く限り、合図を送り続けられるよう設計されています。

オフラインでも帰り道がわかる
見やすいコンパス、正確な現在地、そして出発地点まで案内する軌跡。インターネットは不要です。

記録を残す
起きたことをその場でメモ。時刻、場所、バッテリー残量は自動で保存され、救助隊とすぐに共有できます。

出かける前に備える
行程プラン、オフラインのサバイバルガイド、旅行用チェックリストで準備ができ、待つ間はリマインダーが支えてくれます。

待つ間も落ち着いて
呼吸のガイド、次にやるべき簡単なステップ、そして心を落ち着かせるちょっとしたユーモア。

プライバシーを第一に
アカウント不要。広告なし。トラッキングなし。データはすべてデバイスに保存され、位置情報はあなたが選んだときだけ共有されます。

アプリは日本語に対応しています。サバイバルガイドとジョークは英語のままです。

SOS Lightを応援する（任意）
SOS Lightは無料で使えます。役に立ったら、1回限りのチップか、Yearly Supporterサブスクリプションで応援できます。Supporterには、別のアプリアイコン、追加の呼吸パターン、ジョークとなぞなぞの無制限など、お礼の特典があります。応援しても安全機能は一切変わりません。

Yearly Supporterは自動更新のサブスクリプションです。購入を確定するとApp Storeアカウントに請求されます。現在の期間が終わる24時間以上前に解約しない限り自動的に更新され、更新料金は期間終了前の24時間以内に請求されます。App Storeアカウントの設定からいつでも管理・解約できます。チップは1回限りの支払いで、更新されません。

SOS Lightは公的な緊急サービスの代わりにはなりません。緊急時は、できる限り地域の緊急通報番号に連絡してください。

利用規約：{T}
プライバシーポリシー：{P}""")

L["ko"] = dict(
name="SOS Light: 긴급 상황", subtitle="안전하게, 침착하게, 미리 대비",
keywords="SOS,손전등,나침반,재난,생존,등산,캠핑,여행,안전,구조,오프라인,신호",
promotionalText="모든 안전 기능은 영원히 무료. 한 번의 탭으로 SOS, 오프라인에서도 돌아오는 길 찾기, 기다리는 동안에도 침착하게.",
whatsNew="""SOS Light가 완전히 새로워졌습니다. 손끝으로 느껴지는 버튼을 갖춘 튼튼한 작은 기기입니다.
• 새 앱 아이콘이자 차분한 친구, 턱시도 고양이를 만나보세요
• 새로운 무료 룩 3가지: Steel, Coyote, Glacier
• 위치 탭에서 이동 경로 기록을 더 쉽게 시작
• 이제 SOS 소리가 기본으로 켜져 있으며, 언제든 끌 수 있습니다
• iPad와 iPhone Duo에서 더 넓어진 화면
• 긴 농담과 수수께끼는 이제 스크롤되어 마지막까지 볼 수 있습니다""",
description="""SOS Light는 하이킹, 캠핑, 여행, 그리고 일상을 위한 안전 앱입니다. 문제가 생겼을 때 필요한 모든 것을 한 번의 탭으로 쓸 수 있으며, 모든 안전 기능은 누구에게나, 영원히 무료입니다.

한 번의 탭으로 도움 요청
빛과 소리로 국제 SOS 신호를 보내고, 현지 긴급 번호로 전화하고, 믿을 수 있는 사람에게 내 위치를 보낼 수 있습니다. 배터리가 버티는 한 계속 신호를 보낼 수 있도록 만들었습니다.

오프라인에서도 돌아오는 길 찾기
보기 쉬운 나침반, 정확한 현재 위치, 그리고 출발 지점까지 안내하는 이동 경로. 인터넷이 필요 없습니다.

기록 남기기
일어난 일을 그때그때 기록하세요. 시간, 위치, 배터리가 자동으로 저장되어 구조대와 바로 공유할 수 있습니다.

떠나기 전에 준비하기
여행 계획, 오프라인 생존 가이드, 여행 체크리스트로 미리 준비하고, 기다리는 동안에는 알림이 도와줍니다.

기다리는 동안 침착하게
호흡 가이드, 간단한 다음 단계, 그리고 마음을 가라앉히는 약간의 유머.

처음부터 개인정보 보호
계정 없음. 광고 없음. 추적 없음. 모든 데이터는 기기에만 저장되며, 위치는 직접 선택할 때만 공유됩니다.

앱은 한국어를 지원합니다. 생존 가이드와 농담은 영어로 제공됩니다.

SOS Light 후원하기(선택)
SOS Light는 무료입니다. 도움이 되었다면 일회성 팁이나 Yearly Supporter 구독으로 후원할 수 있습니다. Supporter에게는 감사의 의미로 다른 앱 아이콘, 추가 호흡 패턴, 무제한 농담과 수수께끼 같은 혜택이 제공됩니다. 후원해도 안전 기능은 전혀 달라지지 않습니다.

Yearly Supporter는 자동 갱신 구독입니다. 구매를 확인하면 App Store 계정으로 결제됩니다. 현재 기간이 끝나기 최소 24시간 전에 취소하지 않으면 자동으로 갱신되며, 갱신 요금은 기간 종료 전 24시간 이내에 청구됩니다. App Store 계정 설정에서 언제든지 관리하거나 취소할 수 있습니다. 팁은 일회성 결제이며 갱신되지 않습니다.

SOS Light는 공식 긴급 서비스를 대신하지 않습니다. 긴급 상황에서는 가능한 한 현지 긴급 번호로 연락하세요.

이용 약관: {T}
개인정보 처리방침: {P}""")

L["zh-Hans"] = dict(
name="SOS Light: 紧急求救", subtitle="保持安全、冷静，随时做好准备",
keywords="SOS,手电筒,指南针,求生,户外,徒步,露营,旅行,安全,救援,离线,信号",
promotionalText="所有安全功能永久免费。一键发出 SOS，离线也能找到回去的路，等待时也能保持冷静。",
whatsNew="""SOS Light 全新改版：一台坚固的小设备，按键手感真实。
• 认识燕尾服猫咪：我们的新应用图标，也是沉稳的小伙伴
• 三款全新免费外观：Steel、Coyote 和 Glacier
• 在“位置”标签中更清楚地开始记录轨迹
• SOS 声音现已默认开启，你随时可以关闭
• 在 iPad 和 iPhone Duo 上布局更宽敞
• 较长的笑话和谜语现在可以滚动，不会错过笑点""",
description="""SOS Light 是你徒步、露营、旅行和日常生活中的安全助手。遇到意外时，所需的一切一触即达，而且所有安全功能对所有人永久免费。

一键求救
用灯光和声音发出国际 SOS 信号，拨打当地紧急电话，并把你的位置发送给信任的人。只要电量还在，就能一直发出信号。

离线也能找到回去的路
清晰的指南针、你的精确位置，以及带你回到出发点的轨迹，无需联网。

记录发生的事
随时记下正在发生的事。时间、地点和电量会自动保存，可随时分享给救援人员。

出发前做好准备
行程计划、离线生存指南和旅行清单帮你做好准备，等待时还有提醒陪你坚持。

等待时保持冷静
呼吸引导、简单的下一步，再加一点幽默，让心情平静下来。

注重隐私
无需账户。没有广告。没有追踪。所有内容都保存在你的设备上，只有你选择发送时才会分享位置。

本应用支持简体中文。求生指南和笑话仍为英文。

支持 SOS Light（可选）
SOS Light 可免费使用。如果它对你有帮助，你可以通过一次性打赏或 Yearly Supporter 订阅来支持它。Supporter 可获得感谢小礼物，例如其他应用图标、更多呼吸练习，以及无限量的笑话和谜语。是否支持都不会改变任何安全功能。

Yearly Supporter 是自动续期订阅。确认购买时将从你的 App Store 账户扣款。除非在当前周期结束前至少 24 小时取消，否则订阅会自动续期，续期费用将在周期结束前 24 小时内扣除。你可以随时在 App Store 账户设置中管理或取消订阅。打赏为一次性付款，不会续期。

SOS Light 不能替代官方紧急服务。遇到紧急情况时，请尽可能拨打当地紧急电话。

使用条款：{T}
隐私政策：{P}""")

L["it"] = dict(
name="SOS Light: Emergenza", subtitle="Sicuro, calmo e preparato",
keywords="sos,segnale,torcia,bussola,sopravvivenza,escursionismo,campeggio,viaggio,sicurezza,soccorso,offline",
promotionalText="Tutte le funzioni di sicurezza sono gratuite, per sempre. SOS con un tocco, la strada del ritorno anche offline e calma mentre aspetti.",
whatsNew="""SOS Light ha un look tutto nuovo: un piccolo dispositivo robusto, con tasti che si sentono sotto le dita.
• Ecco il gatto in smoking, la nostra nuova icona e compagno tranquillo
• Tre nuovi look gratuiti: Steel, Coyote e Glacier
• Un modo più chiaro per avviare il percorso nella scheda Posizione
• Il suono SOS ora è attivo di default, e puoi sempre spegnerlo
• Layout più ampi su iPad e iPhone Duo
• Barzellette e indovinelli lunghi ora scorrono, così non perdi mai la battuta finale""",
description="""SOS Light è il tuo compagno di sicurezza per escursioni, campeggio, viaggi e vita di tutti i giorni. Quando qualcosa va storto, tutto ciò che ti serve è a portata di tocco, e tutte le funzioni di sicurezza sono gratuite, per tutti, per sempre.

CHIEDI AIUTO CON UN TOCCO
Invia il segnale SOS internazionale con luce e suono, chiama il numero di emergenza locale e invia la tua posizione a una persona di fiducia. Pensato per continuare a segnalare finché dura la batteria.

RITROVA LA STRADA DEL RITORNO, ANCHE OFFLINE
Una bussola chiara, la tua posizione esatta e un percorso che ti riporta al punto di partenza, senza bisogno di internet.

TIENI UN REGISTRO
Annota ciò che succede, mentre succede. Ora, luogo e batteria vengono salvati per te, pronti da condividere con i soccorritori.

PREPARATI PRIMA DI PARTIRE
Piani di viaggio, una guida di sopravvivenza offline e una checklist di viaggio ti aiutano a prepararti, e i promemoria ti aiutano ad andare avanti mentre aspetti.

RESTA CALMO MENTRE ASPETTI
Respirazione guidata, semplici passi successivi e un po' di umorismo per tranquillizzare la mente.

PRIVACY FIN DALLA PROGETTAZIONE
Nessun account. Nessuna pubblicità. Nessun tracciamento. Tutto resta sul tuo dispositivo, e la tua posizione viene condivisa solo quando lo decidi tu.

L'app è in italiano. La guida di sopravvivenza e le battute restano in inglese.

SOSTIENI SOS LIGHT (FACOLTATIVO)
SOS Light è gratuita. Se ti è utile, puoi sostenerla con una mancia una tantum o con l'abbonamento Yearly Supporter. I Supporter ricevono extra di ringraziamento, come icone alternative dell'app, altri esercizi di respirazione e barzellette e indovinelli illimitati. Sostenere l'app non cambia mai nessuna funzione di sicurezza.

Yearly Supporter è un abbonamento a rinnovo automatico. Il pagamento viene addebitato sul tuo account App Store alla conferma dell'acquisto. Si rinnova automaticamente se non viene annullato almeno 24 ore prima della fine del periodo in corso, e il rinnovo viene addebitato nelle 24 ore precedenti la fine del periodo. Puoi gestirlo o annullarlo in qualsiasi momento nelle impostazioni del tuo account App Store. Le mance sono pagamenti una tantum e non si rinnovano.

SOS Light non sostituisce i servizi di emergenza ufficiali. In caso di emergenza, contatta il numero di emergenza locale ogni volta che puoi.

Termini d'uso: {T}
Informativa sulla privacy: {P}""")

L["nl-NL"] = dict(
name="SOS Light: Noodgeval", subtitle="Veilig, kalm en voorbereid",
keywords="sos,signaal,zaklamp,kompas,overleven,wandelen,kamperen,reizen,veiligheid,redding,offline",
promotionalText="Alle veiligheidsfuncties zijn gratis, voor altijd. SOS met één tik, de weg terug ook offline, en rust terwijl je wacht.",
whatsNew="""SOS Light heeft een compleet nieuwe look: een stevig klein apparaat met knoppen die je voelt.
• Maak kennis met de smokingkat, ons nieuwe app-icoon en rustige maatje
• Drie nieuwe gratis looks: Steel, Coyote en Glacier
• Je route start je nu duidelijker op het tabblad Locatie
• Het SOS-geluid staat nu standaard aan, en je kunt het altijd uitzetten
• Ruimere indeling op iPad en iPhone Duo
• Lange grappen en raadsels scrollen nu, zodat je nooit de clou mist""",
description="""SOS Light is je veiligheidsmaatje voor wandelen, kamperen, reizen en het dagelijks leven. Als er iets misgaat, is alles wat je nodig hebt één tik verwijderd, en alle veiligheidsfuncties zijn gratis, voor iedereen, voor altijd.

MET ÉÉN TIK OM HULP VRAGEN
Zend het internationale SOS-signaal uit met licht en geluid, bel je lokale alarmnummer en stuur je locatie naar iemand die je vertrouwt. Gemaakt om te blijven seinen zolang je batterij het volhoudt.

VIND DE WEG TERUG, OOK OFFLINE
Een duidelijk kompas, je exacte positie en een route die je terugleidt naar je vertrekpunt, zonder internet.

HOUD BIJ WAT ER GEBEURT
Noteer wat er gebeurt, terwijl het gebeurt. Tijd, plaats en batterij worden voor je bewaard, klaar om te delen met hulpverleners.

WEES VOORBEREID VOORDAT JE VERTREKT
Tochtplannen, een offline overlevingsgids en een reischecklist helpen je voorbereiden, en herinneringen helpen je volhouden terwijl je wacht.

BLIJF KALM TERWIJL JE WACHT
Begeleide ademhaling, eenvoudige volgende stappen en een beetje humor om je hoofd tot rust te brengen.

PRIVACY VANAF HET BEGIN
Geen account. Geen advertenties. Geen tracking. Alles blijft op je apparaat, en je locatie wordt alleen gedeeld als jij dat kiest.

De app is in het Nederlands. De overlevingsgids en de grappen blijven in het Engels.

STEUN SOS LIGHT (OPTIONEEL)
SOS Light is gratis. Als de app je helpt, kun je hem steunen met een eenmalige fooi of met het abonnement Yearly Supporter. Supporters krijgen extraatjes als bedankje, zoals andere app-iconen, extra ademhalingspatronen en onbeperkt grappen en raadsels. Steunen verandert nooit iets aan de veiligheidsfuncties.

Yearly Supporter is een automatisch verlengend abonnement. De betaling wordt bij het bevestigen van de aankoop in rekening gebracht via je App Store-account. Het wordt automatisch verlengd, tenzij je het ten minste 24 uur voor het einde van de huidige periode opzegt, en de verlenging wordt binnen 24 uur voor het einde van de periode in rekening gebracht. Je kunt het altijd beheren of opzeggen in de instellingen van je App Store-account. Fooien zijn eenmalige betalingen en worden niet verlengd.

SOS Light is geen vervanging voor officiële hulpdiensten. Bel in een noodgeval waar mogelijk je lokale alarmnummer.

Gebruiksvoorwaarden: {T}
Privacybeleid: {P}""")

L["id"] = dict(
name="SOS Light: Darurat", subtitle="Tetap aman, tenang, dan siap",
keywords="sos,sinyal,senter,kompas,bertahan hidup,pendakian,kemah,perjalanan,keselamatan,penyelamatan,offline",
promotionalText="Semua fitur keselamatan gratis, selamanya. SOS dengan satu ketukan, jalan pulang meski tanpa internet, dan tetap tenang selama menunggu.",
whatsNew="""SOS Light punya tampilan baru: perangkat kecil yang tangguh, dengan tombol yang terasa saat ditekan.
• Kenalan dengan kucing tuksedo, ikon aplikasi baru sekaligus teman yang tenang
• Tiga tampilan gratis baru: Steel, Coyote, dan Glacier
• Cara yang lebih jelas untuk mulai merekam jejak di tab Lokasi
• Suara SOS kini aktif secara bawaan, dan kamu tetap bisa mematikannya
• Tata letak lebih lega di iPad dan iPhone Duo
• Lelucon dan teka-teki panjang kini bisa digulir, jadi kamu tak ketinggalan bagian lucunya""",
description="""SOS Light adalah teman keselamatanmu untuk mendaki, berkemah, bepergian, dan kehidupan sehari-hari. Saat terjadi masalah, semua yang kamu butuhkan cukup satu ketukan, dan semua fitur keselamatan gratis, untuk semua orang, selamanya.

MINTA BANTUAN DENGAN SATU KETUKAN
Kirim sinyal SOS internasional dengan cahaya dan suara, hubungi nomor darurat setempat, dan kirim lokasimu ke orang yang kamu percaya. Dibuat agar terus memberi sinyal selama baterai masih ada.

TEMUKAN JALAN PULANG, BAHKAN TANPA INTERNET
Kompas yang jelas, posisimu yang tepat, dan jejak yang memandumu kembali ke titik awal, tanpa perlu internet.

CATAT YANG TERJADI
Catat apa yang terjadi saat itu juga. Waktu, tempat, dan baterai tersimpan otomatis, siap dibagikan ke tim penyelamat.

BERSIAP SEBELUM BERANGKAT
Rencana perjalanan, panduan bertahan hidup offline, dan daftar periksa perjalanan membantumu bersiap, dan pengingat membantumu bertahan selama menunggu.

TETAP TENANG SELAMA MENUNGGU
Panduan pernapasan, langkah selanjutnya yang sederhana, dan sedikit humor untuk menenangkan pikiran.

PRIVASI SEJAK AWAL
Tanpa akun. Tanpa iklan. Tanpa pelacakan. Semuanya tetap di perangkatmu, dan lokasimu hanya dibagikan saat kamu memilih.

Aplikasi ini berbahasa Indonesia. Panduan bertahan hidup dan leluconnya tetap berbahasa Inggris.

DUKUNG SOS LIGHT (OPSIONAL)
SOS Light gratis digunakan. Jika aplikasi ini membantumu, kamu bisa mendukungnya dengan tip sekali bayar atau langganan Yearly Supporter. Supporter mendapat bonus sebagai ucapan terima kasih, seperti ikon aplikasi alternatif, pola pernapasan tambahan, serta lelucon dan teka-teki tanpa batas. Dukungan tidak pernah mengubah fitur keselamatan apa pun.

Yearly Supporter adalah langganan yang diperpanjang otomatis. Pembayaran ditagihkan ke akun App Store-mu saat kamu mengonfirmasi pembelian. Langganan diperpanjang otomatis kecuali dibatalkan setidaknya 24 jam sebelum periode saat ini berakhir, dan biaya perpanjangan ditagihkan dalam 24 jam sebelum periode berakhir. Kamu bisa mengelola atau membatalkannya kapan saja di pengaturan akun App Store-mu. Tip adalah pembayaran sekali bayar dan tidak diperpanjang.

SOS Light bukan pengganti layanan darurat resmi. Dalam keadaan darurat, hubungi nomor darurat setempat kapan pun kamu bisa.

Ketentuan Penggunaan: {T}
Kebijakan Privasi: {P}""")

for d in L.values():
    d["description"] = d["description"].replace("{T}", TERMS).replace("{P}", PRIVACY)

mode = sys.argv[1] if len(sys.argv) > 1 else "check"

if mode == "check":
    ok = True
    for loc, d in L.items():
        over = [f"{k} {len(d[k])}/{n}" for k, n in LIMITS.items() if d.get(k) is not None and len(d[k]) > n]
        if d["name"] is not None and not d["name"].startswith("SOS Light"): over.append("name must start with SOS Light")
        if PRIVACY not in d["description"] or TERMS not in d["description"]: over.append("link missing")
        print(f"{loc:8}", "OK" if not over else over, "| promo", len(d["promotionalText"]), "| desc", len(d["description"]),
              "| kw", len(d["keywords"] or ""), "| sub", len(d["subtitle"] or ""))
        ok &= not over
    sys.exit(0 if ok else 1)

sys.path.insert(0, os.path.expanduser("~/.appstoreconnect/tools"))
import asc

if mode == "upload":
    have = {x["attributes"]["locale"]: x["id"] for x in asc.get(f"/v1/appInfos/{INFO}/appInfoLocalizations?limit=50")["data"]}
    for loc, d in L.items():
        if d["name"] is None: continue
        attrs = {"name": d["name"], "subtitle": d["subtitle"], "privacyPolicyUrl": PRIVACY}
        if loc in have:
            asc.call("PATCH", f"/v1/appInfoLocalizations/{have[loc]}",
                     {"data": {"type": "appInfoLocalizations", "id": have[loc], "attributes": attrs}})
        else:
            asc.call("POST", "/v1/appInfoLocalizations", {"data": {"type": "appInfoLocalizations",
                     "attributes": {"locale": loc, **attrs},
                     "relationships": {"appInfo": {"data": {"type": "appInfos", "id": INFO}}}}})
        print(loc, "name and subtitle set")
    have = {x["attributes"]["locale"]: x["id"] for x in asc.get(f"/v1/appStoreVersions/{VERSION}/appStoreVersionLocalizations?limit=50")["data"]}
    for loc, d in L.items():
        attrs = {k: d[k] for k in VERSION_KEYS if d[k] is not None}
        if loc not in have:
            r = asc.call("POST", "/v1/appStoreVersionLocalizations", {"data": {"type": "appStoreVersionLocalizations",
                         "attributes": {"locale": loc},
                         "relationships": {"appStoreVersion": {"data": {"type": "appStoreVersions", "id": VERSION}}}}})
            have[loc] = r["data"]["id"]
        if loc != "en-US":
            attrs["supportUrl"] = SUPPORT   # a new language can arrive without one
        asc.call("PATCH", f"/v1/appStoreVersionLocalizations/{have[loc]}",
                 {"data": {"type": "appStoreVersionLocalizations", "id": have[loc], "attributes": attrs}})
        print(loc, "version text set")

elif mode == "verify":
    info = {x["attributes"]["locale"]: x["attributes"] for x in asc.get(f"/v1/appInfos/{INFO}/appInfoLocalizations?limit=50")["data"]}
    ver = {x["attributes"]["locale"]: x["attributes"] for x in asc.get(f"/v1/appStoreVersions/{VERSION}/appStoreVersionLocalizations?limit=50")["data"]}
    for loc, d in L.items():
        bad = [k for k in ("name", "subtitle") if d[k] is not None and info.get(loc, {}).get(k) != d[k]]
        bad += [k for k in VERSION_KEYS if d[k] is not None and ver.get(loc, {}).get(k) != d[k]]
        if info.get(loc, {}).get("privacyPolicyUrl") != PRIVACY: bad.append("privacyPolicyUrl")
        if not ver.get(loc, {}).get("supportUrl"): bad.append("supportUrl")
        print(f"{loc:8}", "OK" if not bad else f"MISMATCH {bad}")
