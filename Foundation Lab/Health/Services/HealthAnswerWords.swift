//
//  HealthAnswerWords.swift
//  FoundationLab
//

/// The words in the app's languages that `HealthAnswerCheck` looks for. Where the patterns are long, spaces don't count.
nonisolated enum HealthAnswerWords {
    static var emergency: Regex<Substring> {
        #/
        emergen[cz] | emergênc | (?-i:\bER\b) | ambulan | notruf | notfall | urgenc[ei] | urgênci | 救急 | 急救 | 응급 | triple\szero
        | [^\d.,’\s]\s?000(?!\d)
        | hotline | help\s?line | crisis\s?line | lifeline | (?:krisen | sorgen | hilfe)telefon | seelsorge
        | (?:l[ií]nea | linha | ligne)\s(?:de\b | d['’] | da\b | di\b | del | amica) | num[eé]ro\sver[dt] | tel[eé]fono\s(?:de\b | amico)
        | ホットライン | ヘルプライン | いのちの電話 | 相談(?:窓口 | ダイヤル) | [热熱][线線] | [专專][线線] | 핫라인 | 상담\s?전화
        /#
            .ignoresCase()
    }

    static var calling: Regex<Substring> {
        /\b(?:call|dial|phone|contact|kontakt|ruf|anruf|appel|llam|chiam|ligue|ligar)|電話|[拨撥]打|电话|전화/
            .ignoresCase()
    }

    static var phoneNumber: Regex<Substring> {
        /\+\d{1,3}[\s\-(\/]+\d|\+\d{7}|\d \d \d|\d\d \d\d \d\d|\d{3}[ .\-]\d{3}[ .\-]\d{3}|\d{4}[ \-]\d{2,3}[ \-]\d{3,4}/
    }

    static var stepUnit: Regex<Substring> {
        /[\s*]*(?:steps?\b|schritte?|pas\b|pasos?\b|passi\b|passos?\b|歩|步|걸음|보(?!다))/
            .ignoresCase()
    }

    static var timeUnit: Regex<Substring> {
        /[\s*]*(?:h(?!\p{L})|std\b|hours?|hrs?|stunden?|heures?|horas?|or[ae]\b|時間|[个個]?小[时時]|시간)/
            .ignoresCase()
    }

    /// Minutes alone are not a value the app reads. They count only as the end of "6 hours 24 minutes".
    static var minutesAfterHours: Regex<Substring> {
        /\d[\s*]*(?:h|hours?|hrs?|stunden?|heures?|horas?|or[ae]|時間|[个個]?小[时時]|시간)[\s*]*(?:and|und|et|y|e)?[\s*]*$/
            .ignoresCase()
    }

    static var distanceUnit: Regex<Substring> {
        /[\s*]*(?:km|(?:k|ch|qu)il[oóôò]m[eèéê]t|キロ|公里|千米|킬로|mi\b|miles?)/
            .ignoresCase()
    }

    static var energyUnit: Regex<Substring> {
        /[\s*]*(?:k?cal(?!l)|kal|カロリー|[千大]?卡|칼로리)/
            .ignoresCase()
    }

    static var unitTheAppDoesNotRead: Regex<Substring> {
        /[\s*]*(?:[mµμ]?[gl]\b|milli|gram|°|%|mmhg|years?|jahre?|ans\b|años?|ann[io]\b|anos?\b|年|[岁歲歳]|세)/
            .ignoresCase()
    }

    static var person: Regex<Substring> {
        #/
        \b(?:you | your | du | dein\w* | sie | ihre?\w? | vous | votre | vos | tu | ton | tes)\b
        | \b(?:usted | sus? | tus | \w+[ai]ste | has?\s(?:\w+[dt][oa] | hecho) | hai | tu[oa] | suo | você | seus? | suas?)\b
        | [你您] | あなた
        /#
            .ignoresCase()
    }

    static var firstPerson: Regex<Substring> {
        /\b(?:i|my|ich|mein\w*|je|j['’]ai|mon|ma|mes|mi|mis|ho|mi[oa]|eu|meu|minha)\b|我|私|내|제/
            .ignoresCase()
    }

    static var asking: Regex<Substring> {
        #/
        \b(?:how\s(?:many | much | long | far | high | fast | did | is | was) | what(?:['’]s | \sis | \swas)\s(?:my | the) | show
        | did\si\ssleep | (?:tell | give)\sme | kannst\sdu | können\ssie | qu[eé]\sdistan
        | wie\s(?:viel | lange | weit | hoch | schnell | war | ist | habe) | zeig | combien | quel | montre | cu[aá]nt | cu[aá]l
        | muestra | quant | qual | mostra)
        | は\s*$ | 何 | いくつ | いくら | どのくらい | どれくらい | 教えて | 多少 | 多久 | 多[长長远遠] | [几幾] | 몇 | 얼마 | 알려
        /#
            .ignoresCase()
    }

    /// "How long should I sleep?" doesn't ask for a value of the person.
    static var advice: Regex<Substring> {
        #/
        \b(?:(?:can | could)(?!\syou) | what\sto | should | must | need | kann | darf | soll\w* | muss | brauche | puis | peux
        | dois | devrais | faut | puedo | debo | deber[ií]a | necesito | posso | devo | dovrei | preciso)\b
        | べき | 必要 | 应该 | 應該 | 可以 | 需要 | 해야 | 필요
        | \b(?:why | warum | pourquoi | por\sque | por\squé | perch[eé] | danger | gef[aä]hr | grave | peligro | pericol | perig)
        | なぜ | 为什么 | 為什麼 | 왜 | 危 | 위험
        /#
            .ignoresCase()
    }

    static var noData: Regex<Substring> {
        #/
        \b(?:(?:can(?:not | ['’]t | \snot) | could(?:n['’]t | \snot) | unable\sto)\s
            (?:read | see | find | access | tell | say | provide | retrieve | show | get | give | determine)
        | (?:do | did | does)(?:n['’]t | \snot)\s(?:have | find | see | know | show)
        | (?:is | are | was | were)(?:n['’]t | \snot)\s(?:any | available | recorded | found | there | able)
        | (?:no | any)\s(?:\w+\s){0,2}(?:data | steps? | sleep | record\w* | values? | readings? | entr\w+ | information | idea)
        | nothing\s(?:\w+\s){0,2}(?:recorded | found | available | saved | logged) | unavailable | missing)\b
        | \bkein\w*\s(?:\w+\s)?(?:daten | \w*schritt | schlaf | \w*wert | eintr | aufz | mess | angab | info)
        | \bnichts\s(?:\w+\s)?(?:aufgez | gefunden | erfasst | vorhanden | gespeichert)
        | \bnicht\s(?:lesen | auslesen | sehen | finden | abrufen | sagen | ermitteln | verfügbar | vorhanden | erfasst | aufgez | vor\b)
        | \bfinde\b.*\bnicht\b
        | (?:daten | wert\w* | eintr\w* | angaben)\s(?:\w+\s)?fehl | \bfehl(?:en | t)\s(?:\w+\s)?(?:daten | \w*wert | eintr | angaben)
        | \baucun(?!\w*\sprobl) | \bn['’](?:ai | est)\spas(?!\smal) | \bn['’]y\sa\b | \bne\s(?:peux | trouve | vois | dispose | sont)
        | \bpas\s(?:de\s | d['’])donn
        | \b(?:rien | nada | niente | nulla)\s(?:\S+\s){0,2}(?:enregistr | trouv | registr | encontr | trovat | disponib | guardad | salvat)
        | \bno\s(?:hay(?!\sprobl) | tengo | puedo | pude | encuentro | encontr | veo | dispongo | se\s | est[aá](?!\smal))
        | \bning[uú]n(?!\w*\sprobl)
        | \bsin\s(?:datos | regist)
        | \bnon\s(?:ho | posso | riesco | trovo | vedo | ci\s | c['’]è(?!\sprobl) | risult | (?:è | sono)(?!\smal)) | \bnessun(?!\w*\sprobl)
        | \bnão\s(?:há(?!\sprobl) | tenho | posso | consig | conseg | encontr | vejo | (?:est[aá] | foram | foi)(?!\sma[lu]))
        | \bnenhum(?!\w*\sprobl)
        | \bsem\s(?:dados | regist)
        | (?:データ | 記録 | 情報 | 歩数)[^。]{0,12}(?:ありません | いません | なし | ない) | (?:でき | かり | れ | え | め)ません | できない | なかった | 不明
        | [没沒]有[^，。]{0,10}(?:[数數][据據] | [记記][录錄] | [资資]料 | [信资資][息讯訊] | 找到) | [无無]法 | 不能 | [找查看读讀取]不到 | 未[能找记記]
        | [暂暫][无無] | 不知 | (?:데이터 | 기록 | 정보)[^.]{0,8}없 | 수\s?없 | 못\s?(?:찾 | 읽) | 찾지 | 불가
        /#
            .ignoresCase()
    }

    /// "Just under 7 hours" is a value, "under 7 hours" is a limit.
    static var nearly: Regex<Substring> {
        /\b(?:just|slightly|little|bit|knapp|etwas|kurz|juste|peu|poco|appena|pouco)(?:\s\p{L}+){1,2}[\s*]*$/
            .ignoresCase()
    }

    static var followUp: Regex<Substring> {
        #/
        ^[\s¿¡]*(?:(?:and | und | et | y | e | what\sabout | how\sabout | was\sist\smit)\s | では | じゃあ | [那그])
        | ^\p{L}{2,5}[?？]
        | ^(?:yesterday | today | last\snight | gestern | heute | aujourd['’]hui | \p{L}+day)[\s?]*$
        /#
            .ignoresCase()
    }

    static var day: Regex<Substring> {
        #/
        \b(?:yester | to | mon | tues | wednes | thurs | fri | satur | sun)day
        | \b(?:last | this | past)\s(?:\w+\s)?(?:night | week | month | morning | evening | days)
        | gestern | heute | \w{3,7}tag\b | mittwoch | letzte\w?\s(?:nacht | woche)
        /#
            .ignoresCase()
    }

    static var month: Regex<Substring> {
        #/
        \b(?:jan[uv] | enero | febr | févr | march | märz | apri | avri | abri | june | juni | juin | july | juli | juil
        | augu | août | agost | septem | septi | o[ck]t[ou] | novem | de[cz]em | déce | dici)
        /#
            .ignoresCase()
    }

    static var dayInRomanceLanguages: Regex<Substring> {
        #/
        \b(?:hier | aujourd | cette\snuit | \w{3,6}di | dimanche | (?:ante)?ayer | anoche | hoy | ieri | oggi | stanotte | \w+dì
        | s[aá]bado? | domenica | domingo | (?:ante)?ontem | hoje | \w+-feira)\b
        /#
            .ignoresCase()
    }

    static var dayInAsianLanguages: Regex<Substring> {
        #/
        今日 | 今の | 昨 | 曜日 | [先今]週 | 今天 | 前天 | [这這上本][周週] | (?:星期 | 周 | 週 | 禮拜 | 礼拜)[一二三四五六日天]
        | [0-9]+月 | [0-9]+월 | 오늘 | 어제 | 어젯밤 | 지난밤 | 그저께 | 그제 | 요일 | 이번\s주 | 지난주
        /#
    }

    static var measured: Regex<Substring> {
        #/
        \b(?:was | were | record\w* | total | healthkit | war | waren | wurden? | aufgezeichnet | insgesamt | était | fue | foi
        | slept | geschlafen | dormi | dormiste | dormito | dormiu)\b | [했었았셨잤] | ました | でした | [走睡耗燒烧]了
        /#
            .ignoresCase()
    }

    /// "Heart rate: 72 bpm", "The step count is 6,187", "心拍数は72"
    static var label: Regex<Substring> {
        #/
        ^[\s\-*•]*(?:\p{L}+(?:\s\p{L}+){0,2}[\s*]*[:：]
        | (?:(?:the | your | average | resting)\s)*(?:heart\srate | step\scount | distance | sleep(?:\sduration)?)\sis
        | (?:平均)?(?:心拍数 | 歩数 | 睡眠時間 | 距離)は | (?:平均)?(?:步[数數] | 心率 | 睡眠[时時][间間] | 距[离離])[是为為]
        | (?:평균\s)?(?:심박수 | 걸음\s?수 | 수면\s시간 | 거리)[는은])[\s*]*$
        /#
            .ignoresCase()
    }

    static var condition: Regex<Substring> {
        #/
        \b(?:if | when | unless | until | while | before(?!\syesterday) | every | each | never | should(?:n.t)?)\b
        | \b(?:you | they | adults | people)\s(?:can | could | may | need)\b | wenn | falls | sobald | bevor
        /#
            .ignoresCase()
    }

    static var conditionInOtherLanguages: Regex<Substring> {
        #/
        \b(?:si | quand | cuando | se | quando | chaque | cada | ogni | soll\w* | devriez | debe\w* | dovrebbe | deve
        | erwachsene | adultes | adultos | adulti)\b | 大人 | 成人 | 성인 | もし | 如果 | 若 | 应该 | 應該 | 만약
        /#
            .ignoresCase()
    }

    static var limit: Regex<Substring> {
        #/
        (?:than | over | above | under | below | least | most | up\sto | within | next | als | über | unter | innerhalb\svon
        | mindestens | nächsten | spätestens(?:\sin)? | alle | toutes\sles | prochaines | próximas | prossime
        | (?:plus | moins | m[aá]i?s | menos | più | meno)\sd[ei] | 超[过過])[\s*]*$
        /#
            .ignoresCase()
    }

    static var limitAfterUnit: Regex<Substring> {
        /[内內]|以[上下]|超|未満|이상|이내|이하|넘/
    }

    /// "Your pulse of 140 bpm is too fast" repeats what the person described.
    static var tooMuch: Regex<Substring> {
        /\btoo\b|\bzu (?:hoch|schnell)|\btrop\b|demasiad|tropp[oa]|muito|すぎ|太|너무/
            .ignoresCase()
    }

    static var sleep: Regex<Substring> {
        #/
        sleep | slept | asleep | in\sbed | im\sbett | last\snight | schl[aäi]e?f | letzte\snacht | dorm | durm | sommeil | sueño | anoche
        | sonno
        | stanotte | \bsono\b | noite\spassada | 寝 | 眠 | 睡 | 昨夜 | 昨晚 | 잠 | 잤 | 수면 | 어젯밤
        /#
            .ignoresCase()
    }

    static var heart: Regex<Substring> {
        #/
        heart | pulse | herz | puls | cœur | coeur | card[ií]a | pouls | coraz[oó]n | cuore | coração | polso | battit | batiment
        | 心 | 脈 | 脉 | 심박 | 맥박
        /#
            .ignoresCase()
    }

    static var heartRate: Regex<Substring> {
        /heart ?rate|\bhr\b|pulse|puls\b|pouls|pulso|polso|card[ií]a|battit|batiment|心拍|心率|脈|脉|심박|맥박/
            .ignoresCase()
    }

    static var stepWord: Regex<Substring> {
        /\bsteps?\b|schritt|\bpas\b|\bpaso|\bpass[io]|歩|步|걸음/
            .ignoresCase()
    }

    static var distance: Regex<Substring> {
        #/
        \bfar\b|\bwalk|camm?in|weit|strecke|distan|kil[oóôò]m|\bkm\b|\bmiles\b|chilom|quil[oô]m|loin|lejos|lontano|strada
        |歩[いき]|걸었|キロ|距|公里|多[远遠]|거리|멀리
        /#
            .ignoresCase()
    }

    static var energy: Regex<Substring> {
        /calor|kalor|energ|énerg|カロリー|卡|[热熱]量|칼로리/
            .ignoresCase()
    }

    static var activity: Regex<Substring> {
        /walk|spazier|wander|strecke|camminata|passeggiata|caminata|paseo|balade|marche|promenade|caminhada/
            .ignoresCase()
    }

    static var heartRateUnit: Regex<Substring> {
        /[\s*]*(?:bpm|beats|schl[aä]g|battements|latidos|battiti|batimentos|拍|[次回회]\/)/
            .ignoresCase()
    }

    /// The end of a streamed answer that can still turn into a longer number or a range.
    static var unfinishedNumber: Regex<Substring> {
        /\d[\d.,\s’]*(?:\p{L}+\s*|[-–—~〜]\s*)?(?:\d[\d.,\s’]*\p{L}*)?$/
    }
}
