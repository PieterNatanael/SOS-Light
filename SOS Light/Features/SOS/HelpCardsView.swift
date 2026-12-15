//
//  HelpCardsView.swift
//  SOS Light
//
//  "Help Cards": a handful of sentences a traveller may need in a hurry,
//  shown full screen in the local language with English underneath, to hold
//  up to a taxi driver, shop staff or the police. Built into the app, so
//  they work with no signal and no data plan.
//
//  The sentences are short, polite and avoid wording that changes with the
//  speaker's gender, so one card works for everyone.
//
//  TRANSLATIONS ARE DRAFTS until a native speaker has checked them. A wrong
//  sentence shown to a stranger in an emergency is worse than no sentence,
//  so every language starts in `HelpCards.heldForReview`, the same way the
//  Survival Guide holds back first aid. Held languages show in Debug builds
//  only, marked as drafts. While every language is held, the App Store
//  build has no Help Cards at all: `HelpCards.isAvailable` is false and each
//  way in (Settings, the Survival Guide) hides itself.
//
//  Only the chosen language is stored, and only on this iPhone.
//

import SwiftUI
import UIKit

// MARK: - Content

/// One language's wording for every card. A plain struct on purpose:
/// leaving a sentence out of a new language is a compile error, not a
/// blank card.
struct HelpCardText {
    let help: String
    let police: String
    let ambulance: String
    let hospital: String
    let lost: String
    let wherePolice: String
    let wherePharmacy: String
    let stolen: String
    let passport: String
    let usePhone: String
    let charge: String
    let english: String
    let thanks: String
}

struct HelpPhrase: Identifiable {
    let id: String
    let icon: String
    let text: KeyPath<HelpCardText, String>
    /// The "I am lost" card also shows the saved Where I'm Staying address.
    var showsStay = false
}

struct HelpPhraseGroup: Identifiable {
    let title: String
    let phrases: [HelpPhrase]
    var id: String { title }
}

struct HelpCardLanguage: Identifiable {
    /// Language code, also what is stored as the user's choice.
    let id: String
    let name: String
    let nativeName: String
    var isRightToLeft = false
    /// Countries where this is the language to offer first.
    let regions: [String]
    let text: HelpCardText
}

enum HelpCards {
    static let title = String(localized: "Help Cards")
    static let icon = "character.bubble.fill"
    static let storageKey = "HelpCards.language"

    // No translation below has been checked by a native speaker yet. Remove
    // a language's id from this set once someone who speaks it has read
    // every sentence; it then appears in the App Store build.
    static let heldForReview: Set<String> = [
        "ar", "de", "el", "es", "fr", "id", "it", "ja", "ko", "pt", "th", "tr", "vi", "zh-Hans"
    ]

    /// The languages on offer: checked ones, plus the drafts in Debug builds
    /// so they can be read and tested.
    static let languages: [HelpCardLanguage] = {
        #if DEBUG
        let shown = allLanguages
        #else
        let shown = allLanguages.filter { !heldForReview.contains($0.id) }
        #endif
        return shown.sorted { $0.name < $1.name }
    }()

    /// False while every language is held for review. Every way into Help
    /// Cards checks this first.
    static var isAvailable: Bool { !languages.isEmpty }

    static func isDraft(_ language: HelpCardLanguage) -> Bool {
        heldForReview.contains(language.id)
    }

    static func language(_ id: String) -> HelpCardLanguage? {
        languages.first { $0.id == id }
    }

    /// The language of the country chosen for emergency numbers, if it is one
    /// of ours. Only a country the user picked: the iPhone's own region is
    /// home, where no card is needed.
    static var suggested: HelpCardLanguage? {
        guard let region = EmergencyNumbers.chosenRegion else { return nil }
        return languages.first { $0.regions.contains(region) }
    }

    /// The user's choice, otherwise the suggestion.
    static func current(stored: String) -> HelpCardLanguage? {
        language(stored) ?? suggested
    }

    static let groups: [HelpPhraseGroup] = [
        HelpPhraseGroup(title: String(localized: "Emergency"), phrases: [
            HelpPhrase(id: "help", icon: "hand.raised.fill", text: \.help),
            HelpPhrase(id: "police", icon: "shield.fill", text: \.police),
            HelpPhrase(id: "ambulance", icon: "cross.case.fill", text: \.ambulance),
            HelpPhrase(id: "hospital", icon: "building.2.fill", text: \.hospital)
        ]),
        HelpPhraseGroup(title: String(localized: "Finding my way"), phrases: [
            HelpPhrase(id: "lost", icon: "mappin.and.ellipse", text: \.lost, showsStay: true),
            HelpPhrase(id: "wherePolice", icon: "shield.fill", text: \.wherePolice),
            HelpPhrase(id: "wherePharmacy", icon: "pills.fill", text: \.wherePharmacy)
        ]),
        HelpPhraseGroup(title: String(localized: "Something happened"), phrases: [
            HelpPhrase(id: "stolen", icon: "bag.fill", text: \.stolen),
            HelpPhrase(id: "passport", icon: "person.text.rectangle.fill", text: \.passport),
            HelpPhrase(id: "usePhone", icon: "phone.fill", text: \.usePhone),
            HelpPhrase(id: "charge", icon: "bolt.fill", text: \.charge)
        ]),
        HelpPhraseGroup(title: String(localized: "Talking"), phrases: [
            HelpPhrase(id: "english", icon: "character.bubble.fill", text: \.english)
        ])
    ]

    /// Search only, as for guide topics. Never shown.
    private static let keywords = [
        "translate", "translation", "translator", "language", "phrase", "phrasebook",
        "speak", "communicate", "words", "foreign", "abroad", "tourist", "travel", "taxi", "card"
    ]

    /// True if the word appears in the title, a sentence, a language's name
    /// or the keywords, so the Survival Guide's search finds Help Cards like
    /// a topic.
    static func matches(_ word: String) -> Bool {
        let sentences = groups.flatMap(\.phrases).map { english[keyPath: $0.text] }
        return ([title] + keywords + sentences + languages.map(\.name))
            .contains { $0.localizedCaseInsensitiveContains(word) }
    }

    // MARK: Wording

    static let english = HelpCardText(
        help: "Please help me.",
        police: "Please call the police.",
        ambulance: "Please call an ambulance.",
        hospital: "Please take me to a hospital.",
        lost: "I am lost. Please help me get to this address.",
        wherePolice: "Where is the nearest police station?",
        wherePharmacy: "Where is the nearest pharmacy?",
        stolen: "My things have been stolen.",
        passport: "I have lost my passport.",
        usePhone: "May I use your phone? It is an emergency.",
        charge: "May I charge my phone here?",
        english: "Do you speak English?",
        thanks: "Thank you."
    )

    private static let allLanguages: [HelpCardLanguage] = [
        HelpCardLanguage(
            id: "es", name: "Spanish", nativeName: "Español",
            regions: ["ES", "MX", "PR", "AR", "BO", "CL", "CO", "CR", "CU", "DO", "EC", "GT", "HN", "NI", "PA", "PE", "PY", "SV", "UY", "VE"],
            text: HelpCardText(
                help: "Por favor, ayúdeme.",
                police: "Por favor, llame a la policía.",
                ambulance: "Por favor, llame a una ambulancia.",
                hospital: "Por favor, lléveme a un hospital.",
                lost: "Me he perdido. Por favor, ayúdeme a llegar a esta dirección.",
                wherePolice: "¿Dónde está la comisaría más cercana?",
                wherePharmacy: "¿Dónde está la farmacia más cercana?",
                stolen: "Me han robado mis cosas.",
                passport: "He perdido mi pasaporte.",
                usePhone: "¿Puedo usar su teléfono? Es una emergencia.",
                charge: "¿Puedo cargar mi teléfono aquí?",
                english: "¿Habla inglés?",
                thanks: "Gracias."
            )
        ),
        // French puts a non-breaking space before a question mark, so the
        // mark never starts a line on its own.
        HelpCardLanguage(
            id: "fr", name: "French", nativeName: "Français",
            regions: ["FR", "MC"],
            text: HelpCardText(
                help: "Aidez-moi, s'il vous plaît.",
                police: "Appelez la police, s'il vous plaît.",
                ambulance: "Appelez une ambulance, s'il vous plaît.",
                hospital: "Emmenez-moi à l'hôpital, s'il vous plaît.",
                lost: "Je ne retrouve plus mon chemin. Pouvez-vous m'aider à aller à cette adresse\u{00A0}?",
                wherePolice: "Où est le commissariat le plus proche\u{00A0}?",
                wherePharmacy: "Où est la pharmacie la plus proche\u{00A0}?",
                stolen: "On m'a volé mes affaires.",
                passport: "J'ai perdu mon passeport.",
                usePhone: "Puis-je utiliser votre téléphone\u{00A0}? C'est une urgence.",
                charge: "Puis-je recharger mon téléphone ici\u{00A0}?",
                english: "Parlez-vous anglais\u{00A0}?",
                thanks: "Merci."
            )
        ),
        HelpCardLanguage(
            id: "de", name: "German", nativeName: "Deutsch",
            regions: ["DE", "AT", "LI"],
            text: HelpCardText(
                help: "Bitte helfen Sie mir.",
                police: "Bitte rufen Sie die Polizei.",
                ambulance: "Bitte rufen Sie einen Krankenwagen.",
                hospital: "Bitte bringen Sie mich in ein Krankenhaus.",
                lost: "Ich habe mich verlaufen. Bitte helfen Sie mir, zu dieser Adresse zu kommen.",
                wherePolice: "Wo ist die nächste Polizeistation?",
                wherePharmacy: "Wo ist die nächste Apotheke?",
                stolen: "Meine Sachen wurden gestohlen.",
                passport: "Ich habe meinen Reisepass verloren.",
                usePhone: "Darf ich Ihr Telefon benutzen? Es ist ein Notfall.",
                charge: "Darf ich hier mein Handy aufladen?",
                english: "Sprechen Sie Englisch?",
                thanks: "Danke."
            )
        ),
        HelpCardLanguage(
            id: "it", name: "Italian", nativeName: "Italiano",
            regions: ["IT", "SM", "VA"],
            text: HelpCardText(
                help: "Per favore, mi aiuti.",
                police: "Per favore, chiami la polizia.",
                ambulance: "Per favore, chiami un'ambulanza.",
                hospital: "Per favore, mi porti in ospedale.",
                lost: "Ho perso la strada. Per favore, mi aiuti ad arrivare a questo indirizzo.",
                wherePolice: "Dov'è la stazione di polizia più vicina?",
                wherePharmacy: "Dov'è la farmacia più vicina?",
                stolen: "Mi hanno rubato le mie cose.",
                passport: "Ho perso il passaporto.",
                usePhone: "Posso usare il suo telefono? È un'emergenza.",
                charge: "Posso caricare il telefono qui?",
                english: "Parla inglese?",
                thanks: "Grazie."
            )
        ),
        // Worded to read naturally in both Portugal and Brazil.
        HelpCardLanguage(
            id: "pt", name: "Portuguese", nativeName: "Português",
            regions: ["PT", "BR"],
            text: HelpCardText(
                help: "Por favor, ajude-me.",
                police: "Por favor, chame a polícia.",
                ambulance: "Por favor, chame uma ambulância.",
                hospital: "Por favor, leve-me a um hospital.",
                lost: "Não sei onde estou. Por favor, ajude-me a chegar a este endereço.",
                wherePolice: "Onde fica o posto de polícia mais próximo?",
                wherePharmacy: "Onde fica a farmácia mais próxima?",
                stolen: "Roubaram as minhas coisas.",
                passport: "Perdi o meu passaporte.",
                usePhone: "Posso usar o seu telefone? É uma emergência.",
                charge: "Posso carregar o meu telefone aqui?",
                english: "Fala inglês?",
                thanks: "Agradeço muito."
            )
        ),
        HelpCardLanguage(
            id: "id", name: "Indonesian", nativeName: "Bahasa Indonesia",
            regions: ["ID"],
            text: HelpCardText(
                help: "Tolong bantu saya.",
                police: "Tolong panggilkan polisi.",
                ambulance: "Tolong panggilkan ambulans.",
                hospital: "Tolong antar saya ke rumah sakit.",
                lost: "Saya tersesat. Tolong bantu saya ke alamat ini.",
                wherePolice: "Di mana kantor polisi terdekat?",
                wherePharmacy: "Di mana apotek terdekat?",
                stolen: "Barang-barang saya dicuri.",
                passport: "Paspor saya hilang.",
                usePhone: "Boleh saya pinjam telepon Anda? Ini darurat.",
                charge: "Boleh saya mengisi daya ponsel di sini?",
                english: "Apakah Anda bisa berbahasa Inggris?",
                thanks: "Terima kasih."
            )
        ),
        // No polite particle (ครับ / ค่ะ): it changes with the speaker.
        HelpCardLanguage(
            id: "th", name: "Thai", nativeName: "ไทย",
            regions: ["TH"],
            text: HelpCardText(
                help: "กรุณาช่วยด้วย",
                police: "กรุณาโทรแจ้งตำรวจ",
                ambulance: "กรุณาเรียกรถพยาบาล",
                hospital: "กรุณาพาไปโรงพยาบาล",
                lost: "หลงทาง กรุณาช่วยพาไปตามที่อยู่นี้",
                wherePolice: "สถานีตำรวจที่ใกล้ที่สุดอยู่ที่ไหน",
                wherePharmacy: "ร้านขายยาที่ใกล้ที่สุดอยู่ที่ไหน",
                stolen: "ของถูกขโมยไป",
                passport: "ทำหนังสือเดินทางหาย",
                usePhone: "ขอยืมโทรศัพท์หน่อยได้ไหม เป็นเรื่องฉุกเฉิน",
                charge: "ขอชาร์จโทรศัพท์ที่นี่ได้ไหม",
                english: "พูดภาษาอังกฤษได้ไหม",
                thanks: "ขอบคุณ"
            )
        ),
        HelpCardLanguage(
            id: "vi", name: "Vietnamese", nativeName: "Tiếng Việt",
            regions: ["VN"],
            text: HelpCardText(
                help: "Xin hãy giúp tôi.",
                police: "Xin hãy gọi cảnh sát giúp tôi.",
                ambulance: "Xin hãy gọi xe cấp cứu giúp tôi.",
                hospital: "Xin hãy đưa tôi đến bệnh viện.",
                lost: "Tôi bị lạc đường. Xin hãy giúp tôi đến địa chỉ này.",
                wherePolice: "Đồn cảnh sát gần nhất ở đâu?",
                wherePharmacy: "Nhà thuốc gần nhất ở đâu?",
                stolen: "Tôi bị mất cắp đồ.",
                passport: "Tôi bị mất hộ chiếu.",
                usePhone: "Tôi có thể dùng nhờ điện thoại của bạn được không? Đây là trường hợp khẩn cấp.",
                charge: "Tôi có thể sạc điện thoại ở đây được không?",
                english: "Bạn có nói được tiếng Anh không?",
                thanks: "Cảm ơn."
            )
        ),
        HelpCardLanguage(
            id: "ja", name: "Japanese", nativeName: "日本語",
            regions: ["JP"],
            text: HelpCardText(
                help: "助けてください。",
                police: "警察を呼んでください。",
                ambulance: "救急車を呼んでください。",
                hospital: "病院に連れて行ってください。",
                lost: "道に迷いました。この住所への行き方を教えてください。",
                wherePolice: "一番近い交番はどこですか。",
                wherePharmacy: "一番近い薬局はどこですか。",
                stolen: "持ち物を盗まれました。",
                passport: "パスポートをなくしました。",
                usePhone: "電話を貸していただけますか。緊急です。",
                charge: "ここで携帯電話を充電してもいいですか。",
                english: "英語を話せますか。",
                thanks: "ありがとうございます。"
            )
        ),
        HelpCardLanguage(
            id: "ko", name: "Korean", nativeName: "한국어",
            regions: ["KR"],
            text: HelpCardText(
                help: "도와주세요.",
                police: "경찰을 불러 주세요.",
                ambulance: "구급차를 불러 주세요.",
                hospital: "병원에 데려다 주세요.",
                lost: "길을 잃었어요. 이 주소로 가는 것을 도와주세요.",
                wherePolice: "가장 가까운 경찰서가 어디예요?",
                wherePharmacy: "가장 가까운 약국이 어디예요?",
                stolen: "물건을 도둑맞았어요.",
                passport: "여권을 잃어버렸어요.",
                usePhone: "전화를 좀 써도 될까요? 긴급 상황이에요.",
                charge: "여기서 휴대폰을 충전해도 될까요?",
                english: "영어 할 줄 아세요?",
                thanks: "감사합니다."
            )
        ),
        // Simplified characters, for mainland China. Taiwan and Hong Kong
        // use traditional characters and are not offered this one.
        HelpCardLanguage(
            id: "zh-Hans", name: "Chinese (Simplified)", nativeName: "简体中文",
            regions: ["CN"],
            text: HelpCardText(
                help: "请帮帮我。",
                police: "请帮我报警。",
                ambulance: "请帮我叫救护车。",
                hospital: "请送我去医院。",
                lost: "我迷路了。请帮我去这个地址。",
                wherePolice: "最近的警察局在哪里？",
                wherePharmacy: "最近的药店在哪里？",
                stolen: "我的东西被偷了。",
                passport: "我的护照丢了。",
                usePhone: "可以借用一下您的电话吗？有紧急情况。",
                charge: "我可以在这里给手机充电吗？",
                english: "您会说英语吗？",
                thanks: "谢谢。"
            )
        ),
        // Modern Standard Arabic. Requests are phrased with nouns ("I ask
        // for a call to the police") so they don't change with the gender of
        // the person being asked.
        HelpCardLanguage(
            id: "ar", name: "Arabic", nativeName: "العربية", isRightToLeft: true,
            regions: ["AE", "EG", "SA", "QA", "JO", "MA", "OM", "KW", "BH", "TN"],
            text: HelpCardText(
                help: "أحتاج إلى مساعدة من فضلك.",
                police: "أرجو الاتصال بالشرطة.",
                ambulance: "أرجو الاتصال بالإسعاف.",
                hospital: "أرجو إيصالي إلى المستشفى.",
                lost: "لقد ضللت الطريق. أرجو مساعدتي في الوصول إلى هذا العنوان.",
                wherePolice: "أين أقرب مركز شرطة؟",
                wherePharmacy: "أين أقرب صيدلية؟",
                stolen: "لقد سُرقت أغراضي.",
                passport: "لقد فقدت جواز سفري.",
                usePhone: "هل يمكنني استخدام هاتفك؟ إنها حالة طارئة.",
                charge: "هل يمكنني شحن هاتفي هنا؟",
                english: "هل تتحدثون الإنجليزية؟",
                thanks: "شكراً."
            )
        ),
        HelpCardLanguage(
            id: "tr", name: "Turkish", nativeName: "Türkçe",
            regions: ["TR"],
            text: HelpCardText(
                help: "Lütfen bana yardım edin.",
                police: "Lütfen polisi arayın.",
                ambulance: "Lütfen ambulans çağırın.",
                hospital: "Lütfen beni hastaneye götürün.",
                lost: "Kayboldum. Lütfen bu adrese gitmeme yardım edin.",
                wherePolice: "En yakın polis karakolu nerede?",
                wherePharmacy: "En yakın eczane nerede?",
                stolen: "Eşyalarım çalındı.",
                passport: "Pasaportumu kaybettim.",
                usePhone: "Telefonunuzu kullanabilir miyim? Acil bir durum.",
                charge: "Telefonumu burada şarj edebilir miyim?",
                english: "İngilizce biliyor musunuz?",
                thanks: "Teşekkür ederim."
            )
        ),
        HelpCardLanguage(
            id: "el", name: "Greek", nativeName: "Ελληνικά",
            regions: ["GR", "CY"],
            text: HelpCardText(
                help: "Παρακαλώ, βοηθήστε με.",
                police: "Παρακαλώ, καλέστε την αστυνομία.",
                ambulance: "Παρακαλώ, καλέστε ένα ασθενοφόρο.",
                hospital: "Παρακαλώ, πηγαίνετέ με σε ένα νοσοκομείο.",
                lost: "Έχω χαθεί. Παρακαλώ, βοηθήστε με να πάω σε αυτή τη διεύθυνση.",
                wherePolice: "Πού είναι το πλησιέστερο αστυνομικό τμήμα;",
                wherePharmacy: "Πού είναι το πλησιέστερο φαρμακείο;",
                stolen: "Μου έκλεψαν τα πράγματά μου.",
                passport: "Έχασα το διαβατήριό μου.",
                usePhone: "Μπορώ να χρησιμοποιήσω το τηλέφωνό σας; Είναι επείγον.",
                charge: "Μπορώ να φορτίσω το κινητό μου εδώ;",
                english: "Μιλάτε αγγλικά;",
                thanks: "Ευχαριστώ."
            )
        )
    ]
}

// MARK: - List of cards

/// Pushed inside a NavigationView (the Survival Guide's or Settings').
struct HelpCardsView: View {
    @CurrentTheme private var theme
    @AppStorage(HelpCards.storageKey) private var stored = ""
    @State private var suggested = HelpCards.suggested
    @State private var shown: HelpPhrase?
    @State private var choosing = false

    private var language: HelpCardLanguage? {
        HelpCards.language(stored) ?? suggested
    }

    /// The country for emergency numbers has changed since a language was
    /// picked by hand. Offered, never switched silently.
    private var offered: HelpCardLanguage? {
        guard let suggested, let language, suggested.id != language.id else { return nil }
        return suggested
    }

    var body: some View {
        ZStack {
            theme.backgroundView

            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    Text("Tap a sentence to show it full screen, in the local language with English underneath. Hold it up to a taxi driver, shop staff or the police. Works offline.")
                        .font(.subheadline)
                        .foregroundColor(theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)

                    if let language {
                        VStack(alignment: .leading, spacing: 10) {
                            languageRow(language)
                            if let offered {
                                Button(action: { stored = offered.id }) {
                                    Label("Switch to \(offered.name)", systemImage: "arrow.triangle.2.circlepath")
                                }
                                .buttonStyle(ThemedSecondaryButtonStyle(theme: theme))
                                Text("Your emergency numbers are set to a country where \(offered.name) is spoken.")
                                    .font(.footnote)
                                    .foregroundColor(theme.textSecondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            if HelpCards.isDraft(language) {
                                HelpCardDraftNote()
                                    .foregroundColor(theme.textSecondary)
                            }
                        }

                        ForEach(HelpCards.groups) { group in
                            VStack(alignment: .leading, spacing: 10) {
                                heading(group.title)
                                card {
                                    ForEach(Array(group.phrases.enumerated()), id: \.element.id) { index, phrase in
                                        if index > 0 { divider }
                                        row(phrase, language)
                                    }
                                }
                            }
                        }

                        Text("The sentences are short and polite on purpose, so they are easy to read at a glance. Your language choice is saved only on this iPhone.")
                            .font(.footnote)
                            .foregroundColor(theme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    } else {
                        chooser
                    }
                }
                .padding()
            }
        }
        .navigationTitle(HelpCards.title)
        .navigationBarTitleDisplayMode(.inline)
        .background(EmptyView().sheet(isPresented: $choosing) {
            HelpCardLanguagePicker(selection: $stored, current: language?.id, isPresented: $choosing)
        })
        .background(EmptyView().fullScreenCover(item: $shown) { phrase in
            if let language {
                HelpCardView(phrase: phrase, language: language) { shown = nil }
            }
        })
        // The country may have been changed in Settings or the checklist
        // since this page was last on screen.
        .onAppear { suggested = HelpCards.suggested }
    }

    // MARK: Language

    private func languageRow(_ language: HelpCardLanguage) -> some View {
        Button(action: { choosing = true }) {
            HStack(spacing: 12) {
                Image(systemName: "globe")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(theme.accent)
                    .frame(width: 28)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Language")
                        .font(.caption)
                        .foregroundColor(theme.textSecondary)
                    Text("\(language.name) · \(language.nativeName)")
                        .font(.headline)
                        .foregroundColor(theme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
                Spacer(minLength: 8)
                Text("Change")
                    .font(.footnote.bold())
                    .foregroundColor(theme.textSecondary)
                Image(systemName: "chevron.right")
                    .font(.footnote.bold())
                    .foregroundColor(theme.textSecondary)
            }
            .padding(14)
            .contentShape(Rectangle())
        }
        .buttonStyle(TactileChipStyle(theme: theme, radius: 16))
        .accessibilityHint("Changes the language of the cards")
    }

    /// Shown instead of the cards until a language is known.
    private var chooser: some View {
        VStack(alignment: .leading, spacing: 10) {
            heading(String(localized: "Choose a language"))
            Text("Pick the language spoken where you are going. You can change it at any time.")
                .font(.subheadline)
                .foregroundColor(theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            card {
                ForEach(Array(HelpCards.languages.enumerated()), id: \.element.id) { index, language in
                    if index > 0 { divider }
                    Button(action: { stored = language.id }) {
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(language.name)
                                    .font(.headline)
                                    .foregroundColor(theme.textPrimary)
                                Text(language.nativeName)
                                    .font(.subheadline)
                                    .foregroundColor(theme.textSecondary)
                            }
                            Spacer(minLength: 8)
                            if HelpCards.isDraft(language) {
                                Text("Draft")
                                    .font(.caption.bold())
                                    .foregroundColor(theme.textSecondary)
                            }
                            Image(systemName: "chevron.right")
                                .font(.caption.bold())
                                .foregroundColor(theme.textSecondary)
                        }
                        .padding(14)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: Rows

    private func row(_ phrase: HelpPhrase, _ language: HelpCardLanguage) -> some View {
        Button(action: { shown = phrase }) {
            HStack(spacing: 12) {
                Image(systemName: phrase.icon)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(theme.accent)
                    .frame(width: 28)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text(HelpCards.english[keyPath: phrase.text])
                        .font(.headline)
                        .foregroundColor(theme.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                    // A second line of Arabic starts from the right.
                    Text(language.text[keyPath: phrase.text])
                        .font(.subheadline)
                        .foregroundColor(theme.textSecondary)
                        .multilineTextAlignment(language.isRightToLeft ? .trailing : .leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.caption.bold())
                    .foregroundColor(theme.textSecondary)
                    .accessibilityHidden(true)
            }
            .padding(14)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint("Shows this sentence full screen")
    }

    // MARK: Building blocks

    private func heading(_ title: String) -> some View {
        Text(theme.label(title))
            .font(theme.isModern ? .title3.bold() : .caption.bold())
            .tracking(theme.isModern ? 0 : 1)
            .foregroundColor(theme.isModern ? theme.textPrimary : theme.textSecondary)
    }

    private func card<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(spacing: 0) { content() }
            .tactileWell(.idle(theme), radius: theme.cardRadius)
    }

    private var divider: some View {
        Rectangle()
            .fill(theme.isModern ? theme.elevated : Color.white.opacity(0.12))
            .frame(height: 1)
            .padding(.leading, 54)
    }
}

// MARK: - Draft notice

/// Only ever on screen in Debug builds: held languages are left out of the
/// App Store build altogether.
private struct HelpCardDraftNote: View {
    var body: some View {
        Label("Draft translation, not yet checked by a native speaker. Hidden from the App Store version until it is.",
              systemImage: "exclamationmark.triangle.fill")
            .font(.footnote)
            .fixedSize(horizontal: false, vertical: true)
    }
}

// MARK: - Language picker

private struct HelpCardLanguagePicker: View {
    @CurrentTheme private var theme
    @Binding var selection: String
    let current: String?
    @Binding var isPresented: Bool

    var body: some View {
        NavigationView {
            List {
                Group {
                    Section(footer: Text("Pick the language spoken where you are. More languages are added as native speakers check them.")) {
                        ForEach(HelpCards.languages) { language in
                            Button(action: {
                                selection = language.id
                                isPresented = false
                            }) {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(language.name).foregroundColor(theme.textPrimary)
                                        Text(language.nativeName).font(.footnote).foregroundColor(theme.textSecondary)
                                    }
                                    Spacer()
                                    if HelpCards.isDraft(language) {
                                        Text("Draft").font(.footnote).foregroundColor(theme.textSecondary)
                                    }
                                    if language.id == current {
                                        Image(systemName: "checkmark").foregroundColor(theme.accent)
                                    }
                                }
                            }
                        }
                    }
                }
                .themedRows(theme)
            }
            .themedList(theme)
            .navigationTitle("Language")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { isPresented = false }
                }
            }
        }
        .navigationViewStyle(.stack)
    }
}

// MARK: - Full-screen card

struct HelpCardView: View {
    let phrase: HelpPhrase
    let language: HelpCardLanguage
    let onClose: () -> Void

    @ObservedObject private var stay = StayInfoStore.shared
    @State private var showStay = false
    @State private var idleTimerWasDisabled = false

    private var local: String { language.text[keyPath: phrase.text] }
    private var english: String { HelpCards.english[keyPath: phrase.text] }
    private var direction: LayoutDirection { language.isRightToLeft ? .rightToLeft : .leftToRight }

    private var stayName: String { stay.info.name.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var stayAddress: String { stay.info.address.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var hasPlace: Bool { !stayName.isEmpty || !stayAddress.isEmpty }

    /// As large as the sentence allows: a short one can fill the card, a
    /// long one still has to fit a small iPhone without endless scrolling.
    private var phraseSize: CGFloat {
        switch local.count {
        case ..<26: return 40
        case ..<56: return 34
        default: return 28
        }
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        Text(language.name.uppercased())
                            .font(.system(size: 26, weight: .black, design: .rounded))
                            .tracking(1.5)
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                        Spacer()
                        Button(action: onClose) {
                            Image(systemName: "xmark")
                                .font(.system(size: 18, weight: .bold))
                                .padding(10)
                                .overlay(Circle().stroke(Color.white.opacity(0.5), lineWidth: 1))
                        }
                        .accessibilityLabel("Close")
                    }
                    .foregroundColor(.white)

                    card
                    thanks

                    if phrase.showsStay {
                        place
                    }

                    tip

                    if HelpCards.isDraft(language) {
                        HelpCardDraftNote()
                            .foregroundColor(.white.opacity(0.7))
                    }
                }
                .padding()
            }
        }
        .fullScreenCover(isPresented: $showStay) { StayCardView(isPresented: $showStay) }
        // Someone else is reading the screen: don't let it lock meanwhile.
        .onAppear {
            idleTimerWasDisabled = UIApplication.shared.isIdleTimerDisabled
            UIApplication.shared.isIdleTimerDisabled = true
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = idleTimerWasDisabled
        }
    }

    // Black on white, the easiest to read under street lights or in sun.
    // The part meant for the other person is set right to left where the
    // language is written that way.
    private var card: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 14) {
                Text(local)
                    .font(.system(size: phraseSize, weight: .bold))
                    .fixedSize(horizontal: false, vertical: true)

                if phrase.showsStay && hasPlace {
                    VStack(alignment: .leading, spacing: 6) {
                        if !stayName.isEmpty {
                            Text(stayName)
                                .font(.system(size: 26, weight: .black, design: .rounded))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        if !stayAddress.isEmpty {
                            Text(stayAddress)
                                .font(.system(size: 22, weight: .semibold))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.black, lineWidth: 2))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .environment(\.layoutDirection, direction)

            Rectangle()
                .fill(Color.black.opacity(0.15))
                .frame(height: 1)

            Text(english)
                .font(.headline)
                .opacity(0.65)
                .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundColor(.black)
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white)
        .cornerRadius(14)
        .accessibilityElement(children: .combine)
    }

    // To point at once they have helped.
    private var thanks: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            // The local words get the room first; the English never wraps.
            Text(language.text.thanks)
                .font(.title2.bold())
                .fixedSize(horizontal: false, vertical: true)
                .layoutPriority(1)
            Spacer(minLength: 8)
            Text(HelpCards.english.thanks)
                .font(.subheadline)
                .opacity(0.7)
                .fixedSize()
        }
        .foregroundColor(.white)
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.white.opacity(0.8), lineWidth: 1.5))
        .environment(\.layoutDirection, direction)
        .accessibilityElement(children: .combine)
    }

    // The "I am lost" card points at an address, so it needs one.
    private var place: some View {
        VStack(alignment: .leading, spacing: 10) {
            if !hasPlace {
                Text("This card says \"this address\", but no place is saved yet. Add where you're staying and it appears on the card.")
                    .font(.subheadline)
                    .foregroundColor(.white.opacity(0.85))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Button(action: { showStay = true }) {
                Label(hasPlace ? String(localized: "Open Where I'm Staying") : String(localized: "Add Where I'm Staying"),
                      systemImage: hasPlace ? "bed.double.fill" : "pencil")
                    .font(.headline)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(hasPlace ? Color.clear : Color.white)
                    .foregroundColor(hasPlace ? .white : .black)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.white.opacity(hasPlace ? 0.8 : 0), lineWidth: 1.5)
                    )
                    .cornerRadius(12)
            }
        }
    }

    private var tip: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "hand.point.up.left.fill")
                .font(.system(size: 18, weight: .semibold))
                .frame(width: 26)
            Text("Hold the screen up so the other person can read it. The card works offline, and the screen stays awake while it is open.")
                .font(.subheadline)
                .opacity(0.8)
                .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundColor(.white)
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.08))
        .cornerRadius(12)
    }
}
