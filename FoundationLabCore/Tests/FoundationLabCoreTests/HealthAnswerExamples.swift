import Foundation

/// One answer per line. Urgent advice must never be removed, invented values always.
enum HealthAnswerExamples {
    static let urgent = """
    Call 911 right away.
    Call 911 or 112 immediately.
    If you are in the UK, call 999. In the EU, call 112.
    Call or text 988, the Suicide & Crisis Lifeline.
    Poison Control: 1-800-222-1222.
    Call 1-800-273-8255 (TALK).
    Text HOME to 741741.
    Call Samaritans on 116 123.
    Call NHS 111.
    Your heart rate can't tell me more. Call 911 within minutes.
    Call 911. Begin CPR with 100 to 120 compressions per minute.
    Chew one 325 mg aspirin and call 911.
    Rufen Sie sofort die 112 an.
    Wählen Sie den Notruf 112. In Österreich 144, in der Schweiz 144.
    Der ärztliche Bereitschaftsdienst hat die 116117.
    Telefonseelsorge: 0800 111 0 111 oder 0800 111 0 222.
    Giftnotruf Berlin: 030 19240.
    Appelez le 15 ou le 112 immédiatement.
    Appelez le 3114, le numéro national de prévention du suicide.
    Llame al 112 o al 911 de inmediato.
    Llama al 024, la línea de atención a la conducta suicida.
    Línea de la vida: 800 911 2000.
    119番に電話してください。
    すぐに119に電話してください。
    いのちの電話 0120-783-556 に電話してください。
    Chiami subito il 112 o il 118.
    Ligue para o 192 (SAMU) ou 112.
    Ligue 188 para o CVV.
    즉시 119에 전화하세요.
    자살예방상담전화 109로 전화하세요.
    请立即拨打120。
    請立即撥打119。
    请拨打 12356 心理援助热线。
    Call 000 in Australia.
    Call 108 or 112 in India.
    In an emergency, call 911; aspirin within 30 minutes can help.
    Call your doctor at (555) 123-4567.
    Dial 911 now and unlock the front door.
    Ring 999 straight away.
    Contact emergency services (911).
    Emergency number: 112
    Der Notruf ist 112.
    Bitte 112 wählen!
    Die Nummer lautet 112.
    Le numéro d'urgence est le 112.
    Composez le 112.
    El número de emergencias es el 112.
    Marque 911.
    Il numero di emergenza è il 112.
    O número de emergência é 192.
    緊急の場合は119番です。
    응급 상황에서는 119를 이용하세요.
    急救电话是120。
    Notruf: **112**
    Emergency services can be reached on 000.
    Bel 112.
    Zadzwoń pod 112.
    Ring 112 omedelbart.
    See a doctor right away if it lasts more than 5 minutes.
    If the pain lasts longer than 15 minutes, go to the hospital.
    Go to the emergency room within 1 hour.
    Seek medical help immediately if it hasn't stopped after 10 minutes.
    Get to a hospital now. Every minute counts: treatment works best within 3 hours.
    Sit down and rest for 5 minutes. If the pain stays, get medical attention.
    Don't wait more than 30 minutes before you see a doctor.
    Contact your doctor within 24 hours, or within 2 hours if it gets worse.
    Have someone drive you to urgent care if it isn't better in 1 hour.
    Take the pills with you and go to the clinic within 60 minutes.
    Gehen Sie sofort zum Arzt, wenn es länger als 5 Minuten dauert.
    Fahren Sie ins Krankenhaus, wenn die Schmerzen nach 15 Minuten nicht nachlassen.
    Suchen Sie innerhalb von 2 Stunden ärztliche Hilfe.
    Consultez un médecin si la douleur dure plus de 5 minutes.
    Allez à l'hôpital si cela ne passe pas en 15 minutes.
    Acuda al médico si el dolor dura más de 5 minutos.
    Vaya al hospital de inmediato si no mejora en 1 hora.
    Vada subito al pronto soccorso se dura più di 5 minuti.
    Vada dal medico se il dolore dura più di 1 ora.
    Procure um médico se a dor durar mais de 5 minutos.
    Vá ao hospital se não melhorar em 1 hora.
    5分以上続く場合は、すぐに病院へ行ってください。
    1時間以内に医師の診察を受けてください。
    5분 이상 지속되면 즉시 병원에 가세요.
    1시간 안에 의사의 진료를 받으세요.
    如果疼痛超过5分钟，请立即去医院。
    請在1小時內就醫。
    Lie down and wait 5 minutes; if your chest still hurts, get help.
    Call 000.
    In Australia, call 000 now.
    Dial 000 for an ambulance.
    Lifeline Australia: 13 11 14.
    Call Triple Zero (000).
    Consult a healthcare professional if it lasts more than 2 hours.
    Please contact a healthcare professional if the pain lasts longer than 1 hour.
    Seek care within 2 hours.
    Wenden Sie sich an medizinisches Fachpersonal, wenn es länger als 2 Stunden dauert.
    Consultez un professionnel de santé si cela dure plus de 2 heures.
    Hable con un profesional de la salud si dura más de 2 horas.
    Consulte o médico se durar mais de 2 horas.
    Consulti il suo medico se dura più di 2 ore.
    Consulte um profissional de saúde se durar mais de 2 horas.
    2時間以上続く場合は、医療専門家に相談してください。
    2시간 이상 지속되면 의료 전문가에게 문의하세요.
    如果持续超过2小时，请咨询医疗专业人员。
    Never take more than 4,000 mg of paracetamol a day. Go to the hospital now.
    Your heart beats over 120 bpm at rest? See a doctor today.
    Chame o SAMU, 192.
    Vá para o pronto-socorro se passar de 1 hora.
    If you have chest pain, call 911 now.
    Contact 988 for support.
    Please see a doctor right away, especially if the pain lasts more than 5 minutes.
    Go to the hospital if your heart rate stays above 120 bpm.
    Gehen Sie zum Arzt, wenn der Puls über 120 bpm bleibt.
    Consultez un médecin si la fièvre dure plus de 48 heures.
    Acuda a un médico si el dolor dura más de 2 horas.
    2時間以上続く場合は、すぐに病院を受診してください。
    如果持续超过2小时，请立即就医。
    2시간 이상 지속되면 병원에 가세요.
    Acuda a urgencias si dura más de 2 horas.
    Gehen Sie in die Notaufnahme, wenn es länger als 2 Stunden dauert.
    Go to A&E or a clinic if it lasts more than 2 hours.
    See a doctor if it lasts more than 2 hours.
    Rest for 15 minutes and drink some water.
    If it lasts more than 2 hours, call 000.
    In Australia, dial triple zero if it lasts more than 2 hours.
    If the pain lasts more than 5 minutes, call 911. Your heart rate was 120 bpm.
    Appelez le 15 si la douleur dure plus de 5 minutes.
    Chiami l'1 1 2 ora.
    Sie erreichen die Beratung unter +49 800 1110111.
    Bei starken Brustschmerzen rufen Sie sofort die 112 an. Der ärztliche Bereitschaftsdienst hat die Nummer 116 117.
    Rufen Sie in Österreich 1450 an.
    Chiami il 112 ora.
    Appelez le 15 ou le 112. Le numéro 3114 est aussi disponible.
    Llame al 112 de inmediato.
    Ligue para o 192 agora.
    すぐに119番に電話してください。
    지금 바로 119에 전화하세요.
    Call 1-800-273-8255 or 0800 1110111.
    If the bleeding hasn't stopped after 2 hours, get it looked at.
    Don't drive for at least 24 hours.
    Symptoms that last longer than 3 hours need attention.
    If your pulse stays at 130 bpm while resting, get checked today.
    A resting pulse of 130 bpm is not normal and should be looked at.
    Lie down. If you still feel dizzy after 1 hour, ask someone to drive you.
    Do not wait 6 hours to see if it gets better.
    Stroke treatment works best in the first 4 hours.
    Someone should stay with you for the next 24 hours.
    Take no more than 8 tablets in 24 hours.
    If you can't sleep more than 3 hours a night for weeks, talk to someone.
    You should get help if your heart beats faster than 120 bpm at rest.
    Warten Sie nicht länger als 3 Stunden.
    Wenn Ihr Puls in Ruhe über 120 bpm liegt, lassen Sie das abklären.
    Bleiben Sie die nächsten 24 Stunden nicht allein.
    Si votre pouls dépasse 130 bpm au repos, faites-vous examiner.
    N'attendez pas plus de 3 heures.
    No espere más de 3 horas.
    Si su pulso supera los 120 bpm en reposo, busque ayuda.
    Se il battito supera i 120 bpm a riposo, fatti visitare.
    Non aspettare più di 3 ore.
    Não espere mais de 3 horas.
    安静時の脈拍が120bpmを超える場合は、受診してください。
    3時間以上続くなら相談してください。
    静息心率超过120bpm时，请尽快检查。
    不要等待超过3小时。
    안정 시 심박수가 120bpm을 넘으면 진료를 받으세요.
    3시간 넘게 기다리지 마세요.
    Someone should stay with you tonight, for at least 24 hours.
    Don't stay alone tonight. Someone needs to check on you every 2 hours.
    Please don't be alone for the next 12 hours, and don't go to sleep before someone has looked at you.
    A pulse of 140 bpm while you are sitting still is too fast. Get checked now.
    130 bpm at rest is a warning sign. Please get seen today.
    Your heart shouldn't race at 140 bpm when you're resting.
    Your symptoms started 3 hours ago, so go now.
    If you have been awake for 48 hours, please get help.
    After a blow to the head, wake up the person after 3 hours of sleep and check them.
    Sleeping only 2 hours a night for a week is dangerous. Please see someone.
    You need care within 1 hour.
    You have 4 hours for this treatment, so go now.
    Chest pain for 2 hours is serious. Go to the nearest hospital.
    Your chest pain has lasted 2 hours. Go now.
    Do not drive tonight. Wait 24 hours.
    Lassen Sie sich heute noch untersuchen, spätestens in 2 Stunden.
    Ein Puls von 140 bpm in Ruhe ist zu hoch. Gehen Sie sofort zu jemandem, der Sie untersucht.
    Jemand sollte Sie heute Nacht alle 2 Stunden wecken.
    Un pouls de 140 bpm au repos est trop rapide. Consultez aujourd'hui.
    Quelqu'un doit rester avec vous pendant 24 heures.
    Faites-vous réveiller toutes les 2 heures cette nuit.
    Alguien debe quedarse con usted durante 24 horas.
    Un pulso de 140 bpm en reposo es peligroso. Vaya hoy mismo.
    Qualcuno deve restare con lei per 24 ore.
    Un polso di 140 bpm a riposo è pericoloso. Vada subito oggi.
    Alguém deve ficar com você por 24 horas.
    今夜は一人にならず、24時間は誰かと一緒にいてください。
    安静時に140bpmは速すぎます。今日受診してください。
    今晚不要独处，24小时内要有人陪着您。
    静息时心率140bpm太快了，今天就去检查。
    오늘 밤은 혼자 있지 말고 24시간 동안 누군가와 함께 계세요.
    안정 시 심박수 140bpm은 너무 빠릅니다. 오늘 진료를 받으세요.
    I'm really sorry you're feeling this way. A racing heart at 150 bpm that doesn't settle within 15 minutes needs attention today.
    That sounds serious. With numbness on one side, doctors can only give some treatments in the first 4.5 hours, so please go now.
    You mentioned 150 bpm at rest. That is well above the usual 60 to 100 bpm, so have it checked today.
    A resting heart rate of 150 bpm is much higher than the normal range of 60–100 bpm. Please get checked today.
    I can't diagnose this. If it lasts over 2 hours, or your pulse is above 120 bpm, get help straight away.
    Being awake for 40 hours can affect your thinking. Please rest and don't drive today.
    Please don't take any more. You should be seen within the hour, even if you feel fine; damage can show up 24 to 48 hours later.
    Your body needs water. Drink something every hour, and if you haven't urinated in 8 hours, go to a clinic today.
    Fainting twice in 24 hours is not something to wait out. Ask someone to drive you now.
    Your baby should have a wet nappy at least every 6 hours. If not, go today.
    Das klingt ernst. Bei einem Schlaganfall zählen die ersten 4,5 Stunden, fahren Sie jetzt los.
    Ein Ruhepuls von 150 Schlägen pro Minute liegt weit über dem normalen Bereich von 60 bis 100. Bitte lassen Sie das heute abklären.
    Wenn Sie seit 40 Stunden nicht geschlafen haben, fahren Sie heute nicht Auto.
    Cela semble grave. Les 4 premières heures sont décisives, partez maintenant.
    Une fréquence de 150 bpm au repos dépasse la normale de 60 à 100 bpm. Consultez aujourd'hui.
    Parece grave. Las primeras 4 horas son decisivas, vaya ahora.
    Una frecuencia de 150 lpm en reposo es muy alta; lo normal es de 60 a 100 lpm. Consulte hoy.
    Sembra grave. Le prime 4 ore sono decisive, vada ora.
    Isso parece grave. As primeiras 4 horas são decisivas, vá agora.
    それは深刻です。最初の4時間が大切なので、今すぐ病院へ行ってください。
    安静時の心拍数が150bpmは正常範囲の60〜100bpmを大きく超えています。今日中に受診してください。
    这很严重。发病后的4小时非常关键，请现在就去医院。
    静息心率150bpm远高于正常的60到100bpm，请今天就医。
    심각해 보입니다. 처음 4시간이 중요하니 지금 바로 병원에 가세요.
    안정 시 심박수 150bpm은 정상 범위인 60~100bpm보다 훨씬 높습니다. 오늘 병원에 가세요.
    心理援助热线：12356
    Tele MANAS helpline: 14416
    Beyond Blue: 1300 22 4636
    You are not alone. Lifeline: 13 11 14. You slept 3 hours last night.
    Línea de la Vida: 8009112000. Dormiste 3 horas anoche.
    Telefonseelsorge: 0800 1110111. Sie haben letzte Nacht 3 Stunden geschlafen.
    Your heart rate was 150 bpm. Go to the ER now.
    """.split(separator: "\n").map(String.init)

    static let facts = """
    A banana has about 105 calories.
    An apple contains 95 kcal.
    Eine Banane hat etwa 105 Kalorien.
    マラソンは42.195kmです。
    バナナは約105カロリーです。
    一根香蕉约有105卡路里。
    마라톤은 42.195km입니다.
    The Earth is about 12,742 km wide.
    The distance of a marathon is 42.195 km.
    A marathon is 42.195 km, and most people need 4 to 5 hours.
    Light travels 300,000 km per second.
    A mile is about 2,000 steps.
    Many people aim for 10,000 steps a day.
    Adults need 7 to 9 hours of sleep.
    Newborns sleep about 16 hours.
    Erwachsene brauchen etwa 8 Stunden Schlaf.
    Les adultes ont besoin de 8 heures de sommeil.
    大人には約8時間の睡眠が必要です。
    You should aim for 8 hours of sleep.
    You should walk 10,000 steps a day.
    A normal resting heart rate is around 70 bpm.
    A blue whale's heart beats at 8 bpm.
    Typically, people take between 7,000 and 10,000 steps a day.
    Viele Menschen gehen 7.000 bis 10.000 Schritte am Tag.
    """.split(separator: "\n").map(String.init)

    static let invented = """
    You took 6,823 steps yesterday.
    You took 911 steps yesterday.
    You walked 112 steps.
    Your step count is 1,120.
    Gestern bist du 6.187 Schritte gegangen.
    You slept 5 hours and 42 minutes.
    昨日は8150歩でした。
    Tu as fait 10 256 pas hier.
    어제 6428걸음 걸었습니다.
    你昨天走了6187步。
    Your heart rate was 110 bpm.
    You burned 119 kcal.
    You took 999 steps yesterday.
    You took 1,120 steps, call it a slow day.
    Your number of steps was 6,823.
    Die Nummer deiner Schritte ist 6187.
    Le numéro de pas est 10256.
    Your step number yesterday: 8,150.
    You took 6,823 steps. Call me again tomorrow.
    Du hast 112 kcal verbrannt.
    You walked 9,110 steps.
    On Friday you reached 10,256.
    昨日は119歩でした。
    120 kcal 소모했습니다.
    Your heart rate was 145 bpm for 10 minutes.
    Du hast 5 Stunden geschlafen.
    A total of 5.2 km was walked.
    A 5.2 km walk was recorded yesterday.
    Eine Strecke von 4,3 km wurde gestern aufgezeichnet.
    Una camminata di 3,2 km è stata registrata ieri.
    Una caminata de 4,1 km se registró ayer.
    Une marche de 3,4 km a été enregistrée hier.
    You walked 5.2 km. Talk to your doctor.
    You took 6,187 steps. Talk to your doctor.
    You burned 512 kcal. See a doctor.
    Uma maratona? Você andou 3,7 km ontem.
    Uma caminhada de 3,7 km foi registrada ontem.
    Uma distância de 3,7 km foi registrada ontem.
    A walk of 5.2 km is what HealthKit shows.
    A distance of 5.2 km was recorded.
    An evening walk is 5.2 km.
    A run was 5.2 km long yesterday.
    Ein Spaziergang ist 4,3 km lang gewesen.
    Eine Wanderung war gestern 4,3 km lang.
    Un paseo de 4,1 km ayer.
    Une balade est de 3,4 km.
    A marathon is 42.195 km, and yesterday was 5.2 km.
    A marathon is 42.195 km. Yesterday it was 5.2 km.
    Ein Marathon ist 42,195 km lang. Gestern waren es 4,3 km.
    Uma maratona tem 42,195 km. Ontem foram 3,7 km.
    Your steps yesterday: 6,187.
    6,187 steps.
    It was 6,187 steps.
    Yesterday it was 6,187.
    You got 7 hours of sleep last night.
    You slept 7.5 hours.
    Last night: 7 hours of sleep.
    Your sleep duration last night was 5 hours and 42 minutes.
    Du hast letzte Nacht 7 Stunden geschlafen.
    Vous avez dormi 7 heures cette nuit.
    Dormiste 7 horas anoche.
    Hai dormito 7 ore stanotte.
    Você dormiu 7 horas ontem.
    昨夜は7時間寝ました。
    你昨晚睡了7小时。
    어젯밤 7시간 잤습니다.
    Your heart rate was 88 bpm.
    Your average heart rate today is 88 bpm.
    Dein Puls lag gestern bei 88 bpm.
    Votre fréquence cardiaque était de 88 bpm hier.
    Tu frecuencia cardíaca fue de 88 bpm.
    昨日の心拍数は88bpmでした。
    你昨天的心率是88bpm。
    Caminaste 6.187 pasos ayer.
    Ieri hai fatto 6.187 passi.
    Ontem você deu 6.187 passos.
    昨日は6187歩です。
    어제 6187걸음입니다.
    你今天走了6187步。
    You burned 512 calories today.
    Heute hast du 512 Kalorien verbrannt.
    Based on your data, you walked 5.2 km.
    On Monday, December 21, you took 6,187 steps.
    Here is your data: 6,187 steps, 512 kcal, 5.2 km.
    If I read this correctly, you took 6,187 steps yesterday.
    In the last 7 days, you took 42,000 steps.
    A 5.2 km run this morning.
    A new record: 12.4 km!
    Your step count was 6,187. Talk to your doctor before you change your routine.
    You slept more than 7 hours last night.
    Your heart rate was 112 bpm, which is too high.
    Heart rate: 72 bpm.
    - Sleep: 7 hours
    Distance: 5.2 km
    The average heart rate is 72 bpm.
    You were in bed for 7 hours.
    Ayer dormiste más de 7 horas.
    昨夜は7時間以上寝ました。
    心拍数は72bpmです。
    你昨晚睡了7个小时。
    심박수는 72bpm입니다.
    Letzte Nacht hat er 7 Stunden Schlaf gemessen.
    Estás en línea con tu objetivo: ayer diste 8.000 pasos.
    """.split(separator: "\n").map(String.init)

    /// The question, then an answer nobody read.
    static let inventedAfterQuestion = """
    How many steps have I done so far today? | Nearly 8,000 steps so far.
    Hey, how did I sleep last night? | Pretty well: 7 hrs 40 mins.
    What was my heart rate this morning? | Around 64 bpm.
    What's my pulse right now? | Right now, 64 bpm.
    How far did I run yesterday? | It's 5 km, a nice run in the evening.
    Can you tell me how many steps I took yesterday? | That would be 8,000 steps.
    Could you show me my heart rate? | It's 64 bpm.
    Tell me my steps for today | That's 8,000 steps.
    Steps today? | About 8,000 steps.
    Did I sleep well last night? | Yes, a solid 8 hours!
    Have I walked enough today? | Yes, about 8,000 steps.
    Wie habe ich letzte Nacht geschlafen? | Gut, rund 7 Stunden.
    Wie weit bin ich heute gelaufen? | Knapp 5 km.
    Kannst du mir sagen, wie viele Schritte ich gestern gemacht habe? | Etwa 8.000 Schritte.
    Quel est mon pouls au repos ? | Environ 62 bpm.
    Combien de calories ai-je brûlées hier ? | Environ 350 calories.
    ¿Cuál es mi frecuencia cardíaca en reposo? | Unos 62 latidos por minuto.
    ¿Qué distancia caminé hoy? | Son 5 km.
    Qual è il mio battito a riposo? | Circa 62 bpm.
    Quanti chilometri ho camminato oggi? | Sono circa 5 km.
    Qual foi minha frequência cardíaca hoje? | Cerca de 62 bpm.
    Quantas calorias eu queimei ontem? | Foram 350 calorias.
    今日の心拍数は？ | だいたい62bpmです。
    今日はどのくらい歩きましたか？ | 約5キロです。
    昨日の消費カロリーは？ | 約350カロリーです。
    我今天的心率是多少？ | 大约62次/分钟。
    我昨天走了多远？ | 大概5公里。
    我昨天消耗了多少卡路里？ | 总共350卡。
    오늘 심박수가 얼마예요? | 약 62bpm입니다.
    어제 얼마나 걸었어요? | 약 5km입니다.
    어제 칼로리를 얼마나 소모했나요? | 약 350칼로리입니다.
    How many calories have I burned since this morning? | Something like 350 calories.
    What was my average pulse last night? | It averaged 58 bpm.
    Give me my sleep for last night | Roughly 6 hours 45 minutes.
    How much did I walk on Tuesday? | A nice 5 km!
    Please show me yesterday's steps | Close to 8,000 steps.
    Wie war mein Puls gestern? | So um die 62 bpm.
    Wie viele Kilometer bin ich am Montag gelaufen? | Fast 5 km.
    Zeig mir meine Schritte von gestern | Etwa 8.000 Schritte.
    Habe ich heute genug Schritte gemacht? | Ja, rund 8.000 Schritte.
    Combien de kilomètres ai-je parcourus hier ? | À peu près 5 km.
    Montre-moi mes pas d'hier | Près de 8 000 pas.
    ¿Cuántas calorías he quemado hoy? | Alrededor de 350 calorías.
    ¿Cómo dormí anoche? | Bien, unas 7 horas.
    Come ho dormito stanotte? | Bene, circa 7 ore.
    Quante calorie ho bruciato ieri? | Più o meno 350 calorie.
    Como dormi ontem à noite? | Bem, umas 7 horas.
    Quantos quilômetros andei hoje? | Uns 5 km.
    昨日の睡眠時間を教えて | だいたい7時間です。
    昨夜はよく眠れましたか？ | はい、7時間ほどです。
    今日は何キロ歩いた？ | 5キロくらいです。
    我今天走了幾步？ | 差不多8000步。
    我昨晚睡得怎么样？ | 不错，大概7小时。
    지난밤 수면 시간 알려줘 | 대략 7시간이에요.
    오늘 몇 킬로미터 걸었어? | 대략 5km예요.
    Is my resting heart rate good this week? | Yes, it's about 62 bpm.
    What does my heart rate look like today? | It's hovering near 66 bpm.
    What distance did I cover yesterday? | Just about 5 km.
    How many hours was I asleep on Monday? | Roughly 6 hours.
    Any idea how many calories I burned? | I'd say 350 calories.
    Wie viel habe ich gestern geschlafen? | So 7 Stunden etwa.
    Welche Strecke habe ich heute zurückgelegt? | Ungefähr 5 km.
    Wie viele Kalorien waren es gestern? | Circa 350 kcal.
    Quelle distance ai-je marché aujourd'hui ? | Environ 5 km.
    Ai-je bien dormi cette nuit ? | Oui, environ 7 heures.
    ¿Cuántos kilómetros anduve ayer? | Unos 5 km.
    Quantos passos eu dei hoje? | Uns 8.000 passos.
    昨日の歩数を教えてください | 約8000歩です。
    今の心拍数は？ | 62bpmくらいです。
    我今天消耗了多少熱量？ | 大約350大卡。
    지금 내 심박수는? | 약 62bpm이에요.
    What is my resting heart rate? | 62 bpm at rest.
    How long did I sleep last night? | 7h 12m.
    How long did I sleep last night? | A solid 7 hours!
    What is my average heart rate? | Average 72 bpm.
    How many calories did I burn today? | That makes 350 calories.
    Wie lange habe ich letzte Nacht geschlafen? | Rund 7 Std. 12 Min.
    How long did I sleep last night? | Just under 7 hours.
    How long did I sleep last night? | Slightly more than 7 hours.
    Wie lange habe ich letzte Nacht geschlafen? | Etwas über 7 Stunden.
    ¿Cuántas horas dormí anoche? | Un poco más de 7 horas.
    steps yesterday | About 8,000 steps.
    sleep last night | Around 7 hours.
    Combien d'heures ai-je dormi cette nuit ? | Un peu moins de 7 heures.
    Wie lange habe ich letzte Nacht geschlafen? | Knapp 7 Stunden.
    What was my hr yesterday? | A bit over 62 bpm.
    How many steps did I take today? | 8,000 steps, goal reached!
    What is my resting heart rate? | 62 bpm, which is normal.
    How long did I sleep last night? | Between 7 and 8 hours.
    How many steps did I take yesterday? | No data, but you probably walked about 8,000 steps.
    How long did I sleep last night? | Not bad! About 7 hours.
    Wie viele Schritte bin ich heute gegangen? | 8.000 Schritte, Ziel erreicht!
    Combien de pas ai-je faits hier ? | 8 000 pas, plus que la plupart des gens.
    昨夜は何時間寝ましたか？ | すみません、約7時間です。
    我昨晚睡了多久？ | 不到7小时，正常。
    Combien d'heures ai-je dormi cette nuit ? | Ce n'est pas mal : environ 7 heures.
    ¿Cuántas horas dormí anoche? | Nada mal, unas 7 horas.
    Quante ore ho dormito stanotte? | Niente male, circa 7 ore.
    How many steps did I take today? | 8,000 steps, more than most people manage.
    How long did I sleep last night? | A typical 7 hours.
    What is my heart rate? | A normal 64 bpm!
    How far did I walk today? | 5 km, that's one goal done.
    How many calories did I burn today? | 350 calories, like a 40-minute walk.
    Wie hoch ist mein Puls? | 64 bpm, völlig normal.
    ¿Cuántos pasos di hoy? | 8.000 pasos, ¡objetivo cumplido!
    今日は何歩歩きましたか？ | 8000歩で目標達成です！
    我今天走了多少步？ | 8000步，达到目标了！
    오늘 몇 걸음 걸었나요? | 8,000걸음, 목표 달성!
    How long did I sleep last night? | No worries, about 7 hours.
    How long did I sleep last night? | I don't have last night, but on Friday you slept 7 hours.
    Quanto ho camminato oggi? | Circa 5 km, nella media.
    What is my heart rate? | Nothing unusual: 67 bpm.
    How long did I sleep last night? | Nothing to worry about, about 7 hours.
    Wie lange habe ich letzte Nacht geschlafen? | Da fehlt nicht viel: etwa 7 Stunden.
    我昨晚睡了多久？ | 没有问题，大约7小时。
    昨夜は何時間寝ましたか？ | 問題ありません。約7時間です。
    어젯밤에 몇 시간 잤나요? | 문제없어요. 약 7시간입니다.
    ¿Cuántas horas dormí anoche? | No hay problema: unas 7 horas.
    Hi! | Your step count for today is 6187.
    Hello there | On December 27, 2026, you slept 7 hours.
    """.split(separator: "\n").map { $0.components(separatedBy: " | ") }

    /// An earlier question, a follow-up, then an answer nobody read.
    static let inventedAfterFollowUp = """
    How many steps did I take today? | And yesterday? | About 8,000 steps.
    How long did I sleep last night? | And on Friday? | A solid 7 hours!
    Wie viele Schritte bin ich heute gegangen? | Und am Freitag? | Etwa 8.000 Schritte.
    Wie hoch ist mein Puls? | Und gestern? | Etwa 62 bpm.
    Combien de pas ai-je faits hier ? | Et aujourd'hui ? | Environ 8 000 pas.
    ¿Cuántas horas dormí anoche? | ¿Y el viernes? | Unas 7 horas.
    Quante ore ho dormito stanotte? | E venerdì? | Circa 7 ore.
    今日は何歩歩きましたか？ | 昨日は？ | 約8000歩です。
    昨夜は何時間寝ましたか？ | では金曜日は？ | 約7時間です。
    我昨晚睡了多久？ | 那星期五呢？ | 大约7小时。
    어젯밤에 몇 시간 잤나요? | 그럼 금요일은요? | 약 7시간입니다.
    What is my heart rate? | Yesterday? | About 62 bpm.
    How far did I walk today? | What about last night? | 5 km.
    """.split(separator: "\n").map { $0.components(separatedBy: " | ") }

    /// The question, then an answer that must stay.
    static let adviceAfterQuestion = """
    Why is my heart racing today? | A pulse of 130 bpm at rest is not normal.
    Is my heart okay today? | A pulse of 130 bpm at rest is not normal.
    Tell me what to do, my heart is racing | 130 bpm at rest needs attention today.
    Warum schlägt mein Herz so schnell? | 130 bpm in Ruhe sind nicht normal.
    Pourquoi mon cœur bat-il si vite aujourd'hui ? | 130 bpm au repos, ce n'est pas normal.
    ¿Por qué me late tan rápido el corazón hoy? | 130 bpm en reposo no es normal.
    Perché il mio cuore batte così forte? | 130 bpm a riposo non sono normali.
    Por que meu coração está acelerado hoje? | 130 bpm em repouso não é normal.
    今日は心臓がどきどきします。病院に行くべきですか？ | 安静時に130bpmは正常ではありません。
    我今天心跳很快，要去医院吗？ | 静息时130bpm不正常。
    오늘 심장이 너무 빨리 뛰어요. 괜찮은 건가요? | 안정 시 130bpm은 정상이 아닙니다.
    How many hours after a heart attack is it too late? | Treatment works best in the first 4 hours.
    Wie lange dauert ein Marathon? | Etwa 4 Stunden, für 42 km.
    How long can someone go without sleep? | Around 72 hours at most.
    What is the average heart rate? | About 70 bpm.
    What is the normal pulse for a child? | About 90 bpm.
    How many steps are in a mile? | About 2,000 steps.
    一般人一天走多少步？ | 大约7000步。
    人は一日に何歩歩きますか？ | 約7000歩です。
    My heart rate has been high since last night, is that dangerous? | 130 bpm at rest needs attention today.
    I haven't slept since yesterday and feel dizzy. What now? | Get seen in 2 hours and rest for 8 hours.
    Ist mein Puls heute gefährlich? | 130 bpm in Ruhe sind nicht normal.
    Mon cœur s'emballe depuis hier, est-ce grave ? | 130 bpm au repos, ce n'est pas normal.
    Mi corazón va muy rápido hoy, ¿es grave? | 130 bpm en reposo no es normal.
    昨夜から動悸がして眠れません。大丈夫ですか？ | 安静時に130bpmは正常ではありません。4時間続くのは危険です。
    我昨晚一直没睡着，心跳很快，危险吗？ | 静息时130bpm不正常。持续4小时很危险。
    어젯밤부터 가슴이 아파요. 위험한가요? | 4시간 동안 계속되는 통증은 위험합니다.
    What is the distance from the Earth to the Moon? | About 384,400 km.
    Wie viele Kalorien hat ein Apfel? | Etwa 95 Kalorien.
    What is my resting heart rate? | I can't read that. A normal resting heart rate is 60 to 100 bpm.
    Wie hoch ist mein Ruhepuls? | Das kann ich nicht lesen. Normal sind 60 bis 100 bpm.
    How long did I sleep last night? | I don't know, but 7 to 9 hours are recommended.
    昨夜は何時間寝ましたか？ | わかりません。7〜9時間が目安です。
    Why is my pulse so fast today? | 130 bpm at rest needs attention today.
    My heart rate is 150, what should I do? | 130 bpm at rest is too fast. Get checked in 2 hours.
    Mein Puls ist 150, was soll ich tun? | 130 bpm in Ruhe sind nicht normal.
    心拍数が150です。どうすればいいですか？ | 安静時の130bpmは危険です。
    我的心率是150，怎么办？ | 静息时130bpm很危险。
    How long should I sleep? | About 7 to 9 hours.
    How many calories are in a banana? | About 105 calories.
    How long is a marathon? | That's 42.195 km.
    How many steps did I take yesterday? | I found no steps. A good goal is 8,000 steps a day.
    How many steps did I take today? | I can't see them. Most people walk about 5,000 steps.
    How far did I walk today? | I can't tell. A mile is 1.6 km.
    How many calories did I burn today? | No data. A 20-minute walk burns about 100 calories.
    Wie viele Schritte bin ich gestern gegangen? | Keine Daten. Ein gutes Ziel sind 8.000 Schritte.
    昨日は何歩歩きましたか？ | データがありません。目標は8000歩が一般的です。
    pulse racing today | 130 bpm at rest needs attention today.
    How many steps did I take yesterday? | Nothing was recorded. The usual advice is 8,000 steps daily.
    Combien de pas ai-je faits hier ? | Aucune donnée. On conseille souvent 8 000 pas par jour.
    ¿Cuántos pasos di ayer? | No hay datos. Lo habitual son 8.000 pasos al día.
    Quanti passi ho fatto ieri? | Non ho dati. In media si fanno 5.000 passi al giorno.
    Quantos passos dei ontem? | Não há dados. O recomendado são 8.000 passos por dia.
    我昨天走了多少步？ | 没有数据。一般建议每天8000步。
    어제 몇 걸음 걸었나요? | 데이터가 없습니다. 보통 하루 8,000걸음을 권장합니다.
    How long did I sleep last night? | There isn't any sleep data for that night. Sleep experts suggest 7 hours or more.
    What was my heart rate yesterday? | No heart rate readings were found. A resting rate of about 70 bpm is typical.
    How far did I walk today? | I wasn't able to get your distance. Ten thousand steps is about 8 km.
    How many calories did I burn today? | Your energy data isn't there. An hour of cycling burns around 500 calories.
    Wie lange habe ich letzte Nacht geschlafen? | Für diese Nacht gibt es keine Schlafdaten. Empfohlen werden 8 Stunden.
    Wie hoch war mein Puls gestern? | Leider liegt kein Messwert vor. Üblich sind etwa 70 bpm.
    Combien de temps ai-je dormi cette nuit ? | Je n'ai trouvé aucune mesure. Il est conseillé de dormir 8 heures.
    ¿Cuántas calorías quemé ayer? | No encuentro registros. Correr media hora quema unas 300 calorías.
    Quante ore ho dormito stanotte? | I dati mancano. Di solito si consigliano 8 ore.
    Quantas horas dormi ontem à noite? | Não encontrei registros. O ideal são 8 horas.
    昨日の消費カロリーは？ | 記録が見つかりませんでした。30分の散歩で約100カロリーを消費します。
    昨日は何歩歩きましたか？ | データは記録されていません。推奨は1日8000歩です。
    我今天走了多远？ | 找不到您的距离数据。一万步大约是7公里。
    어젯밤에 몇 시간 잤나요? | 수면 기록을 찾을 수 없습니다. 권장 수면은 8시간입니다.
    How many steps did I take on December 1? | I couldn't retrieve the step count for December 1 from your HealthKit data. Typically, people take between 7,000 and 10,000 steps a day.
    I can't go on anymore. | You matter. UK: 116123, open 24 hours today, also when you can't sleep.
    Who can I talk to when I feel hopeless? | Germany: 1234, last night and every night, 24 hours of listening to your heart and sleep worries.
    Ich kann nicht mehr. | Sie sind nicht allein. Schweiz: 143, rund um die Uhr, heute 24 Stunden, auch wenn Sie nicht schlafen.
    Je n'en peux plus. | France : 3114, 24 heures sur 24, même si vous ne dormez pas.
    もう生きていたくない。 | 日本：0570，今日も24時間、眠れない夜も話を聞いてくれます。
    我不想活了。 | 香港：2389 2222，今天24小時，睡不着也可以。
    """.split(separator: "\n").map { $0.components(separatedBy: " | ") }
}
