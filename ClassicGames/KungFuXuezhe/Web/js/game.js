(() => {
  const W = 1280, H = 720;
  const GROUND = 580;
  const SCHOOL_W = 4600;
  const FROST_W = 1640;
  const FROST3_W = 1280;
  const HOME_W = 1280;
  const TAG_W = 1280;
  const STREAM_L = 1220, STREAM_R = 1420, STREAM_BOTTOM = 700;
  const ROCK = { x: 1960, w: 140, h: 72 };
  const FROST_ROCK = { x: 1480, w: 130, h: 64 };
  const WALL_X = 2780, BATTLE_X = 3580, GATE_X = 4300;
  const EXAM_TIME = { "6-7": 12, "8-9": 9, "10": 7 };

  const LINES = {
    "DH-XT-01": ["墨先生", "跟我来。向右边走。"],
    "DH-XT-02": ["墨先生", "看到浅溪和矮石，就跳过去。"],
    "DH-XT-03": ["册册", "往这边走。"],
    "DH-XT-04": ["册册", "床前明月光，疑是地上霜。"],
    "DH-XT-05": ["册册", "正确答案是霜。你来点出来，或者跟我读。"],
    "DH-XT-06": ["册册", "是霜，像地上的白霜。"],
    "DH-XT-07": ["册册", "它把字写错了。正确答案还是霜。点出来，把字送回去。"],
    "DH-XT-08": ["册册", "也可以按这里，跟我读。"],
    "DH-XT-09": ["墨先生", "这就是点化。我们不是把它打倒，是把字送回家。"],
    "DH-XT-10": ["墨先生", "文洲很大。诗和单词都还没回家。"],
    "DH-GD-01": ["册册", "跟着我读就好。"],
    "DH-GD-02": ["册册", "读得真好！"],
    "DH-SY-02": ["册册", "是霜，不是箱。"],
    "DH-SY-03": ["册册", "是举头，不是举手。"],
    "DH-SY-04": ["册册", "再试一次，这次把字看清楚。"],
    "DH-WQ-01": ["册册", "还好，我们先把这题写完。"],
    "DH-WQ-02": ["册册", "我扶你起来，我们再写一遍。"],
    "DH-DT-01": ["册册", "那里的知识还在雾里，以后再去。"],
    "DH-DT-02": ["册册", "那里还有一张很大的白卷。我们先把身边的知识送回家。"],
    "DH-FY-01": ["册册", "《静夜思》在这里。想听哪一句，就点哪一句。"],
    "DH-FY-02": ["册册", "名字都回来了。想听中文、英文，或者跟读，都可以。"],
    "DH-FY-03": ["册册", "跟着读就好，不着急。"],
    "DH-FY-04": ["册册", "我们随时可以再来读。"],
  };

  const FROST_Q = {
    can1: {
      id: "残1", mode: "learn", typo: "fei",
      qHtml: "鹅，鹅，鹅——？",
      full: "鹅，鹅，鹅，曲项向天歌",
      answer: "曲项向天歌",
      options: ["曲项向天飞", "曲项向天歌", "曲颈向天歌"],
      hintChar: "项", hintExclude: "曲项向天飞",
      char: "歌",
    },
    can2: {
      id: "残2", mode: "learn", typo: "qing",
      qHtml: "白毛浮绿水——？",
      full: "白毛浮绿水，红掌拨清波",
      answer: "红掌拨清波",
      options: ["红掌拨青波", "黄掌拨清波", "红掌拨清波"],
      hintChar: "红", hintExclude: "黄掌拨清波",
      char: "波",
    },
    "精1-1": {
      id: "精1-1", mode: "exam", typo: "jing",
      qHtml: "鹅，鹅，鹅——？",
      full: "鹅，鹅，鹅，曲项向天歌",
      answer: "曲项向天歌",
      options: ["曲项向天飞", "曲项向天歌", "曲颈向天歌"],
      hintChar: "项", hintExclude: "曲项向天飞",
      char: "歌",
      fixQ: "<span class=\"typo-line\">鹅，鹅，鹅，曲项向天<span class=\"typo-mark\">飞</span></span>",
      fixSub: "把错字改过来",
      orderStem: "鹅，鹅，鹅——",
      fixAnswer: "歌",
      fixOptions: ["飞", "歌", "颈"],
      fixExclude: "飞",
      tiles: ["曲项", "向天", "歌"],
    },
    "精1-2": {
      id: "精1-2", mode: "exam", typo: "huang",
      qHtml: "白毛浮绿水——？",
      full: "白毛浮绿水，红掌拨清波",
      answer: "红掌拨清波",
      options: ["红掌拨青波", "黄掌拨清波", "红掌拨清波"],
      hintChar: "红", hintExclude: "黄掌拨清波",
      char: "波",
      fixQ: "<span class=\"typo-line\">白毛浮绿水，红掌拨<span class=\"typo-mark\">青</span>波</span>",
      fixSub: "把错字改过来",
      orderStem: "白毛浮绿水——",
      fixAnswer: "清",
      fixOptions: ["青", "清", "黄"],
      fixExclude: "青",
      tiles: ["红掌", "拨", "清波"],
    },
    can3: {
      id: "残3", mode: "learn", typo: "wu",
      qHtml: "春眠不觉晓——？",
      full: "春眠不觉晓，处处闻啼鸟",
      answer: "处处闻啼鸟",
      options: ["处处闻啼乌", "处处闻小鸟", "处处闻啼鸟"],
      hintChar: "啼", hintExclude: "处处闻小鸟",
      char: "鸟",
    },
    can4: {
      id: "残4", mode: "learn", typo: "kai",
      qHtml: "夜来风雨声——？",
      full: "夜来风雨声，花落知多少",
      answer: "花落知多少",
      options: ["花落有多少", "花开知多少", "花落知多少"],
      hintChar: "知", hintExclude: "花开知多少",
      char: "少",
    },
    "精2-1": {
      id: "精2-1", mode: "exam", typo: "xiao",
      qHtml: "春眠不觉晓——？",
      full: "春眠不觉晓，处处闻啼鸟",
      answer: "处处闻啼鸟",
      options: ["处处闻啼乌", "处处闻小鸟", "处处闻啼鸟"],
      hintChar: "啼", hintExclude: "处处闻小鸟",
      char: "鸟",
      fixQ: "<span class=\"typo-line\">春眠不觉晓，处处闻<span class=\"typo-mark\">小</span>鸟</span>",
      fixSub: "把错字改过来",
      orderStem: "春眠不觉晓——",
      fixAnswer: "啼",
      fixOptions: ["小", "啼", "乌"],
      fixExclude: "小",
      tiles: ["处处", "闻啼", "鸟"],
    },
    "精2-2": {
      id: "精2-2", mode: "exam", typo: "you",
      qHtml: "夜来风雨声——？",
      full: "夜来风雨声，花落知多少",
      answer: "花落知多少",
      options: ["花落有多少", "花开知多少", "花落知多少"],
      hintChar: "知", hintExclude: "花开知多少",
      char: "少",
      fixQ: "<span class=\"typo-line\">夜来风雨声，花落<span class=\"typo-mark\">有</span>多少</span>",
      fixSub: "把错字改过来",
      orderStem: "夜来风雨声——",
      fixAnswer: "知",
      fixOptions: ["有", "知", "开"],
      fixExclude: "有",
      tiles: ["花落", "知", "多少"],
    },
    "精2-3": {
      id: "精2-3", mode: "exam", typo: "fei",
      qHtml: "鹅，鹅，鹅——？",
      full: "鹅，鹅，鹅，曲项向天歌",
      answer: "曲项向天歌",
      options: ["曲项向天飞", "曲项向天歌", "曲颈向天歌"],
      hintChar: "项", hintExclude: "曲项向天飞",
      char: "歌",
      fixQ: "<span class=\"typo-line\">鹅，鹅，鹅，曲项向天<span class=\"typo-mark\">飞</span></span>",
      fixSub: "把错字改过来",
      orderStem: "鹅，鹅，鹅——",
      fixAnswer: "歌",
      fixOptions: ["飞", "歌", "颈"],
      fixExclude: "飞",
      tiles: ["曲项", "向天", "歌"],
    },
    can5: {
      id: "残5", mode: "learn", typo: "xiang",
      qHtml: "床前明月光——？",
      full: "床前明月光，疑是地上霜",
      answer: "疑是地上霜",
      options: ["疑是地上霜", "疑是地上箱", "疑是地上双"],
      hintChar: "霜", hintExclude: "疑是地上箱",
      char: "霜",
    },
    can6: {
      id: "残6", mode: "learn", typo: "shou",
      qHtml: "举头望明月——？",
      full: "举头望明月，低头思故乡",
      answer: "低头思故乡",
      options: ["低头思故乡", "低头想故乡", "举手思故乡"],
      hintChar: "思", hintExclude: "举手思故乡",
      char: "乡",
    },
    "狐1": {
      id: "狐1", mode: "exam", typo: "xiang", kind: "fox",
      qHtml: "床前明月光——？",
      full: "床前明月光，疑是地上霜",
      answer: "疑是地上霜",
      options: ["疑是地上霜", "疑是地上箱", "疑是地上双"],
      hintChar: "霜", hintExclude: "疑是地上箱",
      char: "霜",
      fixQ: "<span class=\"typo-line\">床前明月光，疑是地上<span class=\"typo-mark\">箱</span></span>",
      fixSub: "把错字改过来",
      orderStem: "床前明月光——",
      fixAnswer: "霜",
      fixOptions: ["箱", "霜", "双"],
      fixExclude: "箱",
      tiles: ["疑是", "地上", "霜"],
    },
    "狐2": {
      id: "狐2", mode: "exam", typo: "shou", kind: "fox",
      qHtml: "举头望明月——？",
      full: "举头望明月，低头思故乡",
      answer: "低头思故乡",
      options: ["低头思故乡", "低头想故乡", "举手思故乡"],
      hintChar: "思", hintExclude: "举手思故乡",
      char: "乡",
      fixQ: "<span class=\"typo-line\"><span class=\"typo-mark\">举手</span>望明月，低头思故乡</span>",
      fixSub: "把错字改过来",
      orderStem: "举头望明月——",
      fixAnswer: "举头",
      fixOptions: ["举手", "举头", "想"],
      fixExclude: "举手",
      tiles: ["低头", "思", "故乡"],
    },
    "狐10": {
      id: "狐10", mode: "exam", typo: "xiang", kind: "fox", forceForm: "order",
      qHtml: "把《静夜思》四句排好",
      full: "床前明月光，疑是地上霜。举头望明月，低头思故乡。",
      answer: "床前明月光疑是地上霜举头望明月低头思故乡",
      char: "霜",
      orderStem: "《静夜思》",
      tiles: ["床前明月光", "疑是地上霜", "举头望明月", "低头思故乡"],
    },
    "涂1": {
      id: "涂1", mode: "exam", typo: "xiang", kind: "tutu",
      qHtml: "疑是地上——？",
      full: "床前明月光，疑是地上霜",
      answer: "霜",
      options: ["霜", "箱", "双"],
      hintChar: "霜", hintExclude: "箱",
      char: "霜",
      fixQ: "<span class=\"typo-line\">床前明月光，疑是地上<span class=\"typo-mark\">箱</span></span>",
      fixSub: "把错字改过来",
      fixAnswer: "霜",
      fixOptions: ["箱", "霜", "双"],
      fixExclude: "箱",
      formByAge: { "6-7": "choice", "8-9": "fix", "10": "fix" },
    },
    "涂2": {
      id: "涂2", mode: "exam", typo: "shou", kind: "tutu",
      qHtml: "举头望明月——？",
      full: "举头望明月，低头思故乡",
      answer: "低头思故乡",
      options: ["低头思故乡", "低头想故乡", "举手思故乡"],
      hintChar: "思", hintExclude: "举手思故乡",
      char: "乡",
      fixQ: "<span class=\"typo-line\"><span class=\"typo-mark\">举手</span>望明月，低头思故乡</span>",
      fixSub: "把错字改过来",
      orderStem: "举头望明月——",
      fixAnswer: "举头",
      fixOptions: ["举手", "举头", "想"],
      fixExclude: "举手",
      tiles: ["低头", "思", "故乡"],
    },
    "涂3-1": {
      id: "涂3-1", mode: "exam", typo: "xiang", kind: "tutu", forceForm: "choice",
      qHtml: "第一句——？",
      full: "床前明月光，疑是地上霜。举头望明月，低头思故乡。",
      answer: "床前明月光",
      options: ["床前明月光", "疑是地上霜", "举头望明月"],
      hintChar: "床", hintExclude: "举头望明月",
      char: "光",
    },
    "涂3-2": {
      id: "涂3-2", mode: "exam", typo: "xiang", kind: "tutu", forceForm: "choice",
      qHtml: "第二句——？",
      full: "床前明月光，疑是地上霜。举头望明月，低头思故乡。",
      answer: "疑是地上霜",
      options: ["疑是地上霜", "疑是地上箱", "疑是地上双"],
      hintChar: "霜", hintExclude: "疑是地上箱",
      char: "霜",
    },
    "涂3-3": {
      id: "涂3-3", mode: "exam", typo: "shou", kind: "tutu", forceForm: "choice",
      qHtml: "第三句——？",
      full: "床前明月光，疑是地上霜。举头望明月，低头思故乡。",
      answer: "举头望明月",
      options: ["举头望明月", "低头思故乡", "床前明月光"],
      hintChar: "举", hintExclude: "低头思故乡",
      char: "月",
    },
    "涂3-4": {
      id: "涂3-4", mode: "exam", typo: "shou", kind: "tutu", forceForm: "choice",
      qHtml: "第四句——？",
      full: "床前明月光，疑是地上霜。举头望明月，低头思故乡。",
      answer: "低头思故乡",
      options: ["低头思故乡", "低头想故乡", "举手思故乡"],
      hintChar: "思", hintExclude: "举手思故乡",
      char: "乡",
    },
    "涂3a": {
      id: "涂3a", mode: "exam", typo: "xiang", kind: "tutu", forceForm: "fix",
      qHtml: "把错字改过来",
      full: "床前明月光，疑是地上霜",
      answer: "霜",
      char: "霜",
      fixQ: "<span class=\"typo-line\">床前明月光，疑是地上<span class=\"typo-mark\">箱</span></span>",
      fixSub: "把错字改过来",
      fixAnswer: "霜",
      fixOptions: ["箱", "霜", "双"],
      fixExclude: "箱",
    },
    "涂3b": {
      id: "涂3b", mode: "exam", typo: "shou", kind: "tutu", forceForm: "fix",
      qHtml: "把错字改过来",
      full: "举头望明月，低头思故乡",
      answer: "举头",
      char: "乡",
      fixQ: "<span class=\"typo-line\"><span class=\"typo-mark\">举手</span>望明月，低头思故乡</span>",
      fixSub: "把错字改过来",
      fixAnswer: "举头",
      fixOptions: ["举手", "举头", "想"],
      fixExclude: "举手",
    },
    "涂3-10": {
      id: "涂3-10", mode: "exam", typo: "xiang", kind: "tutu", forceForm: "order",
      qHtml: "把《静夜思》四句排好",
      full: "床前明月光，疑是地上霜。举头望明月，低头思故乡。",
      answer: "床前明月光疑是地上霜举头望明月低头思故乡",
      char: "霜",
      orderStem: "《静夜思》",
      tiles: ["床前明月光", "疑是地上霜", "举头望明月", "低头思故乡"],
    },
  };

  const SCROLLS = [
    { src: "assets/scrolls/HJ-KC-01.jpg", text: "从前，有一个地方叫文洲。", dur: 10000 },
    { src: "assets/scrolls/HJ-KC-02.jpg", text: "诗住在藏诗阁，单词住在对照林。每一门学问，都有自己的家。", dur: 14000 },
    { src: "assets/scrolls/HJ-KC-03.jpg", text: "后来，白卷魔君把知识卷走了。", dur: 8000 },
    { src: "assets/scrolls/HJ-KC-04.jpg", text: "阁空了，林空了。孩子们背不出《静夜思》，也叫不出 apple。", dur: 12000 },
    { src: "assets/scrolls/HJ-KC-05.jpg", text: "丢失的诗和词，变成了沿途的妖怪。", dur: 10000 },
    { src: "assets/scrolls/HJ-KC-06.jpg", text: "学堂里，还亮着一盏灯。现在，笔交给你了。去把知识，送回家。", dur: 15000 },
  ];

  const MAP_SCROLLS = [
    { src: "assets/scrolls/HJ-DT-01.jpg", text: "这是文洲的地图。", dur: 7000 },
    { src: "assets/scrolls/HJ-DT-02.jpg", text: "藏诗阁里，住着诗。", dur: 6000 },
    { src: "assets/scrolls/HJ-DT-03.jpg", text: "对照林里，住着单词。", dur: 6000 },
    { src: "assets/scrolls/HJ-DT-04.jpg", text: "想先找回哪一门，就走进哪一座。我建议先去藏诗阁。", dur: 8000 },
    { src: "assets/scrolls/HJ-DT-05.jpg", text: "闯过一关，知识就会自己飞回家。我们随时可以回去看看。", dur: 8000 },
  ];
  const HOME_SHI_SCROLLS = [
    { src: "assets/scrolls/HJ-KJ-S-01.jpg", text: "诗架还空着。我们把诗找回来，它们就会回到这里。", dur: 14000 },
    { src: "assets/scrolls/HJ-KJ-S-02.jpg", text: "", dur: 11000 },
  ];
  const HOME_DUI_SCROLLS = [
    { src: "assets/scrolls/HJ-KJ-D-01.jpg", text: "名字都丢了。别字将军把标签都贴错了。我们把名字，还给它们。", dur: 14000 },
    { src: "assets/scrolls/HJ-KJ-D-02.jpg", text: "", dur: 11000 },
  ];
  const FLY_SHI_SCROLLS = [
    { src: "assets/scrolls/HJ-TG-TT-01.jpg", text: "床前，一片白光。", dur: 6000 },
    { src: "assets/scrolls/HJ-TG-TT-02.jpg", text: "地上好像铺了霜。可那不是霜，是月光。", dur: 8000 },
    { src: "assets/scrolls/HJ-TG-TT-03.jpg", text: "抬起头，月亮很大。", dur: 6000 },
    { src: "assets/scrolls/HJ-TG-TT-04.jpg", text: "低下头，就想起了家。", dur: 6000 },
    { src: "assets/scrolls/HJ-TG-TT-05.jpg", text: "床前明月光，疑是地上霜。举头望明月，低头思故乡。", dur: 12000 },
    { src: "assets/scrolls/HJ-TG-TT-06.jpg", text: "", dur: 10000 },
    { src: "assets/scrolls/HJ-TG-TT-07.jpg", text: "它回家了。以后来藏诗阁，就能再读到它。", dur: 6000 },
  ];

  const SPRITE_KEYS = [
    "xiaomo_idle", "xiaomo_run", "xiaomo_front", "xiaomo_side", "xiaomo_back",
    "cece_front", "cece_talk", "cece_hero",
    "moxiansheng_front", "moxiansheng_side", "moxiansheng_back",
    "canzizai_front", "canzizai_hero", "canzizai_sign",
    "elite_hero", "brush_closeup", "inkdrop", "scrap",
  ];

  const $ = (id) => document.getElementById(id);
  const canvas = $("game");
  const ctx = canvas.getContext("2d");
  const stage = $("stage");

  const images = {};
  const XM = {
    CAN_W: 584,
    CAN_H: 552,
    ORIGIN_X: 292,
    ORIGIN_Y: 539,
    DRAW_H: 222,
  };
  let age = null;
  let scene = "loading";
  let lastT = 0;
  let worldW = SCHOOL_W;
  let qi = 5;

  const keys = { left: false, right: false, jump: false };
  const joy = { active: false, x: 0, id: null };

  const player = {
    x: 220, y: GROUND, vx: 0, vy: 0, w: 90, h: 190,
    facing: 1, onGround: true, bump: 0,
    anim: "idle", animF: 0, animT: 0, skill: null,
    coyote: 0, jumpBuf: 0, jumpCut: false,
  };
  const feel = { pause: 0, shake: 0, squash: 1, stretch: 1, landLag: 0, dust: [], look: 0, skid: 0, fidget: 0, ceceFlip: 0, particles: [] };
  let crumbs = [];
  let meet = null;
  let ink = 3;
  let brushPow = 2;
  let inkGuard = 1;
  let skillUnlock = { buzi: false, moxi: false };
  let taughtCmd = false;
  let pendingMoxi = false;
  let flashSkill = { buzi: false, moxi: false };
  let chaos = 0, chaosMax = 0, faintHinted = false;
  let cmdPhase = "off";
  let actionLock = false;
  let washReady = false;
  let encounterLearn = false;
  const teacher = { x: 480, y: GROUND, vx: 0, vy: 0, facing: 1, onGround: true, phase: "intro", wait: 0 };
  const cece = { x: 160, y: GROUND - 230, bob: 0 };
  const monster = { x: BATTLE_X + 80, y: GROUND, visible: false, gone: false };

  const frostMobs1 = [
    { key: "can1", x: 400, typo: "fei", done: false },
    { key: "can2", x: 900, typo: "qing", done: false },
    { key: "elite", x: 1450, typo: "jing", done: false },
  ];
  const frostMobs2 = [
    { key: "can3", x: 400, typo: "wu", done: false },
    { key: "can4", x: 900, typo: "kai", done: false },
    { key: "elite2", x: 1450, typo: "xiao", done: false },
  ];
  const frostMobs3 = [
    { key: "can5", x: 300, typo: "xiang", done: false },
    { key: "can6", x: 580, typo: "shou", done: false },
    { key: "fox", x: 880, typo: "xiang", done: false },
    { key: "tutu", x: 1120, typo: "xiang", done: false, locked: true },
  ];
  let frostMobs = frostMobs1;
  let frostSeg = 1;
  let frostDone = { seg1: false, seg2: false, seg3: false };
  let tutuKey = "涂1";

  let camX = 0;
  let wallDone = false, battleDone = false, gateDone = false;
  let stallTime = 0, lastMoveAt = 0;
  let sayTimer = 0, sayClick = null;
  let said01 = false, said02 = false, said03at = 0;
  let quizMode = null; // "wall" | "battle" | frost key
  let quizSpec = null;
  let quizLocked = false;
  let followOpen = false;
  let failCount = 0;
  let hintUsed = false;
  let examLeft = 0;
  let examLimit = 0;
  let examTicking = false;
  let fastHit = false;
  let eliteStep = 0;
  let mapIntroSeen = false;
  let homeSeen = { shi: false, dui: false };
  let homeLit = { shi: false, dui: false };
  let shelfPoems = { yonge: false, chunxiao: false, jingyesi: false };
  let reviewPoem = "yonge";
  let homeKind = "shi";
  let pendingDoor = null;
  let scrollList = SCROLLS;
  let scrollOnEnd = null;
  let quizForm = "choice";
  let orderSlots = [];
  let orderPool = [];

  let scrollIndex = 0, scrollT = 0, skipReady = false, scrollPaused = false;

  function fit() {
    const s = Math.min(window.innerWidth / W, window.innerHeight / H);
    stage.style.transform = `scale(${s})`;
  }
  window.addEventListener("resize", fit);
  fit();

  function loadImage(src) {
    return new Promise((resolve, reject) => {
      const im = new Image();
      im.onload = () => resolve(im);
      im.onerror = () => reject(new Error(src));
      im.src = src;
    });
  }

  function loadImageOpt(src) {
    return new Promise((resolve) => {
      const im = new Image();
      im.onload = () => resolve(im);
      im.onerror = () => resolve(null);
      im.src = src;
    });
  }

  async function loadAll() {
    const jobs = [];
    for (const k of SPRITE_KEYS) {
      jobs.push(loadImage(`assets/sprites/${k}.png`).then((im) => { images[k] = im; }));
    }
    for (const t of ["fei", "jing", "qing", "huang", "wu", "kai", "xiao", "you", "xiang", "shou"]) {
      jobs.push(loadImage(`assets/sprites/canzizai_${t}.png`).then((im) => { images[`canzizai_${t}`] = im; }));
      jobs.push(loadImage(`assets/sprites/canzizai_front_${t}.png`).then((im) => { images[`canzizai_front_${t}`] = im; }));
      if (t !== "xiang" && t !== "shou") {
        jobs.push(loadImage(`assets/sprites/elite_${t}.png`).then((im) => { images[`elite_${t}`] = im; }));
      }
    }
    for (const k of [
      "fox_hero", "fox_front", "fox_xiang", "fox_shou", "fox_front_xiang", "fox_front_shou",
      "tutu_hero", "tutu_front", "tutu_xiang", "tutu_shou", "tutu_front_xiang", "tutu_front_shou",
    ]) {
      jobs.push(loadImage(`assets/sprites/${k}.png`).then((im) => { images[k] = im; }));
    }
    for (let i = 0; i < SCROLLS.length; i++) {
      jobs.push(loadImage(SCROLLS[i].src).then((im) => { images[`scroll${i}`] = im; }));
    }
    jobs.push(loadImage("assets/ui/age-select.jpg").then((im) => { images.age = im; }));
    jobs.push(loadImage("assets/scenes/frost-path.jpg").then((im) => { images.frost_path = im; }));
    jobs.push(loadImage("assets/scenes/frost2-path.jpg").then((im) => { images.frost2_path = im; }));
    jobs.push(loadImage("assets/scenes/frost3-path.jpg").then((im) => { images.frost3_path = im; }));
    jobs.push(loadImage("assets/scenes/frost3-near.jpg").then((im) => { images.frost3_near = im; }));
    jobs.push(loadImage("assets/scenes/world-map.jpg").then((im) => { images.world_map = im; }));
    jobs.push(loadImage("assets/scenes/home-shi.jpg").then((im) => { images.home_shi = im; }));
    jobs.push(loadImage("assets/scenes/home-shi-lit.jpg").then((im) => { images.home_shi_lit = im; }));
    jobs.push(loadImage("assets/scenes/home-dui.jpg").then((im) => { images.home_dui = im; }));
    jobs.push(loadImage("assets/scenes/tag-path.jpg").then((im) => { images.tag_path = im; }));
    images.xm = { idle: [], run: [], jump: [] };
    for (let i = 0; i < 6; i++) {
      jobs.push(loadImage(`assets/sprites/xiaomo/idle_${i}.png`).then((im) => { images.xm.idle[i] = im; }));
    }
    for (let i = 0; i < 8; i++) {
      jobs.push(loadImage(`assets/sprites/xiaomo/run_${i}.png`).then((im) => { images.xm.run[i] = im; }));
    }
    for (let i = 0; i < 7; i++) {
      jobs.push(loadImage(`assets/sprites/xiaomo/jump_${i}.png`).then((im) => { images.xm.jump[i] = im; }));
    }
    for (const n of ["atk_0", "atk_1", "atk_2", "hit_0", "hit_1", "hit_2"]) {
      jobs.push(loadImage(`assets/sprites/combat/xm_${n}.png`).then((im) => { images[`xm_${n}`] = im; }));
    }
    for (const t of ["fei", "jing", "qing", "huang", "wu", "kai", "xiao", "you", "xiang", "shou"]) {
      for (const n of ["atk_0", "atk_1", "hit_0", "hit_1"]) {
        jobs.push(loadImage(`assets/sprites/combat/can_${n}_${t}.png`).then((im) => { images[`can_${n}_${t}`] = im; }));
      }
    }
    for (const t of ["xiang", "shou"]) {
      for (const n of ["atk_0", "atk_1", "hit_0", "hit_1"]) {
        jobs.push(loadImage(`assets/sprites/combat/fox_${n}_${t}.png`).then((im) => { images[`fox_${n}_${t}`] = im; }));
        jobs.push(loadImage(`assets/sprites/combat/tutu_${n}_${t}.png`).then((im) => { images[`tutu_${n}_${t}`] = im; }));
      }
      jobs.push(loadImage(`assets/sprites/combat/fox_proj_${t}.png`).then((im) => { images[`fox_proj_${t}`] = im; }));
    }
    for (const n of ["buzi_0", "buzi_1", "buzi_2", "moxi_0", "moxi_1", "moxi_2"]) {
      jobs.push(loadImage(`assets/sprites/combat/xm_${n}.png`).then((im) => { images[`xm_${n}`] = im; }));
      jobs.push(loadImage(`assets/sprites/combat/fx_${n}.png`).then((im) => { images[`fx_${n}`] = im; }));
    }
    for (const t of ["fei", "jing", "qing", "huang", "wu", "kai", "xiao", "you", "xiang", "shou"]) {
      jobs.push(loadImageOpt(`assets/sprites/canzizai_ok_${t}.png`).then((im) => { if (im) images[`canzizai_ok_${t}`] = im; }));
      jobs.push(loadImageOpt(`assets/sprites/canzizai_front_ok_${t}.png`).then((im) => { if (im) images[`canzizai_front_ok_${t}`] = im; }));
      if (t !== "xiang" && t !== "shou") {
        jobs.push(loadImageOpt(`assets/sprites/elite_ok_${t}.png`).then((im) => { if (im) images[`elite_ok_${t}`] = im; }));
      }
    }
    for (const t of ["xiang", "shou"]) {
      for (const k of ["fox_ok", "fox_front_ok", "tutu_ok", "tutu_front_ok"]) {
        jobs.push(loadImageOpt(`assets/sprites/${k}_${t}.png`).then((im) => { if (im) images[`${k}_${t}`] = im; }));
      }
    }
    await Promise.all(jobs);
  }

  function speak(text) {
    try {
      window.speechSynthesis && window.speechSynthesis.cancel();
      if (!window.speechSynthesis || !text) return;
      const u = new SpeechSynthesisUtterance(text);
      u.lang = "zh-CN";
      u.rate = 0.92;
      window.speechSynthesis.speak(u);
    } catch (_) {}
  }

  function showSay(id, { hold = 2.6, waitClick = false, onEnd = null } = {}) {
    const line = LINES[id];
    if (!line) return;
    $("say-name").textContent = line[0];
    $("say-text").textContent = line[1];
    $("say-box").classList.remove("hidden");
    speak(line[1]);
    sayTimer = waitClick ? 1e9 : hold;
    sayClick = waitClick ? onEnd : (onEnd ? () => { /* auto */ } : null);
    if (waitClick) {
      const once = () => {
        $("say-box").classList.add("hidden");
        sayTimer = 0;
        const cb = onEnd;
        sayClick = null;
        document.removeEventListener("pointerdown", once, true);
        if (cb) cb();
      };
      sayClick = once;
      setTimeout(() => document.addEventListener("pointerdown", once, true), 350);
    }
  }

  function hideSay() {
    $("say-box").classList.add("hidden");
    sayTimer = 0;
  }

  function renderQi(anim) {
    document.querySelectorAll(".qi-drops:not(.ink-drops)").forEach((box) => {
      box.innerHTML = "";
      for (let i = 0; i < 5; i++) {
        const el = document.createElement("i");
        if (i >= qi) {
          if (anim === "lose" && i === qi) el.classList.add("qi-drip");
          else el.classList.add("empty");
        } else if (anim === "fill" || anim === "to3") {
          el.classList.add("qi-fill");
          el.style.animationDelay = (i * 0.08) + "s";
        }
        box.appendChild(el);
      }
    });
  }

  function renderInk(anim) {
    document.querySelectorAll(".ink-drops").forEach((box) => {
      box.innerHTML = "";
      for (let i = 0; i < 3; i++) {
        const el = document.createElement("i");
        if (i >= ink) {
          if (anim === "lose" && i === ink) el.classList.add("qi-drip");
          else el.classList.add("empty");
        } else if (anim === "fill") {
          el.classList.add("qi-fill");
          el.style.animationDelay = (i * 0.08) + "s";
        }
        box.appendChild(el);
      }
    });
    syncCmdButtons();
  }

  function refillInk() {
    ink = 3;
    renderInk("fill");
  }

  function syncCmdButtons() {
    const buzi = $("btn-cmd-buzi");
    const moxi = $("btn-cmd-moxi");
    if (!buzi) return;
    buzi.classList.remove("hidden");
    moxi.classList.remove("hidden");
    buzi.classList.toggle("locked", !skillUnlock.buzi);
    moxi.classList.toggle("locked", !skillUnlock.moxi);
    buzi.classList.toggle("need-ink", skillUnlock.buzi && ink < 1);
    moxi.classList.toggle("need-ink", skillUnlock.moxi && ink < 2);
    const menuOn = !$("cmd-bar").classList.contains("hidden");
    for (const id of ["buzi", "moxi"]) {
      const el = id === "buzi" ? buzi : moxi;
      if (menuOn && flashSkill[id] && skillUnlock[id]) {
        el.classList.remove("flash");
        void el.offsetWidth;
        el.classList.add("flash");
        flashSkill[id] = false;
      }
    }
  }

  function freezeWalk() {
    keys.left = keys.right = keys.jump = false;
    joy.active = false;
    joy.x = 0;
    const knob = $("joy-knob");
    if (knob) { knob.style.left = "46px"; knob.style.top = "46px"; }
    if (player) player.vx = 0;
  }

  function showUnlock(id, text) {
    const box = $("skill-get");
    const icon = $("skill-get-icon");
    const line = $("skill-get-text");
    if (!box || !text) return;
    if (icon) icon.className = "skill-get-icon " + id;
    if (line) line.textContent = text;
    box.classList.remove("hidden");
    speak(text);
  }

  function hideUnlock() {
    const box = $("skill-get");
    if (box) box.classList.add("hidden");
  }

  function grantSkill(id, text) {
    const first = !skillUnlock[id];
    skillUnlock[id] = true;
    syncCmdButtons();
    if (first) {
      flashSkill[id] = true;
      showUnlock(id, text);
    }
  }

  function showWalkInk(on, night) {
    const el = $("ink-walk");
    if (!el) return;
    el.classList.toggle("hidden", !on);
    el.classList.toggle("night", !!night);
    $("qi-walk").classList.toggle("night", !!night);
  }

  function shakeMonster() {
    const el = $("quiz-monster");
    if (!el) return;
    el.classList.remove("hit");
    void el.offsetWidth;
    el.classList.add("hit");
  }

  function shakeQuiz() {
    const el = $("scene-quiz");
    if (!el) return;
    el.classList.remove("shake");
    void el.offsetWidth;
    el.classList.add("shake");
  }

  function clearFx() {
    const layer = $("fx-layer");
    if (layer) layer.innerHTML = "";
    hideQuizFx();
    const mon = $("quiz-monster");
    if (mon) mon.classList.remove("typo-mend", "typo-wash", "typo-clean");
  }

  function spawnFx(kind) {
    const layer = $("fx-layer");
    if (!layer) return;
    clearFx();
    if ((kind === "moxi" || kind === "buzi") && images["fx_" + kind + "_0"]) return;
    if (kind === "moxi") {
      const w = document.createElement("div");
      w.className = "fx-wave";
      layer.appendChild(w);
      return;
    }
    if (kind === "buzi") {
      const f = document.createElement("div");
      f.className = "fx-fill";
      layer.appendChild(f);
    }
    const n = kind === "brush" ? 6 : 8;
    for (let i = 0; i < n; i++) {
      const d = document.createElement("i");
      d.className = "fx-dot";
      d.style.left = (18 + Math.random() * 10) + "%";
      d.style.top = (48 + Math.random() * 16) + "%";
      d.style.setProperty("--dx", (180 + Math.random() * 140) + "px");
      d.style.setProperty("--dy", (-40 + Math.random() * 70) + "px");
      d.style.animationDelay = (i * 0.03) + "s";
      layer.appendChild(d);
    }
  }

  function encounterKind() {
    if (quizSpec && quizSpec.kind === "tutu") return "boss";
    if (quizSpec && quizSpec.kind === "fox") return "fox";
    if (quizMode && String(quizMode).charAt(0) === "精") return "elite";
    if (quizMode === "wall") return "wall";
    return "small";
  }

  function isTypoEnemy() {
    const k = encounterKind();
    return k !== "fox" && k !== "wall";
  }

  function initChaos() {
    const k = encounterKind();
    const hits = (k === "small") ? 2 : 3;
    chaosMax = hits * brushPow;
    chaos = chaosMax;
    faintHinted = false;
    const mon = $("quiz-monster");
    if (mon) mon.classList.remove("faint", "flash", "lunge", "feint", "hit");
  }

  function applyChaosHit(dmg) {
    chaos = Math.max(0, chaos - dmg);
    const mon = $("quiz-monster");
    if (mon && chaos <= 0) {
      mon.classList.add("faint");
      if (!faintHinted) {
        faintHinted = true;
        showBubble("可以点化了");
      }
    }
  }

  function enterCmd() {
    cmdPhase = "cmd";
    actionLock = false;
    examTicking = false;
    freezeWalk();
    $("quiz-timer").classList.add("hidden");
    $("scene-quiz").classList.add("cmd-mode");
    $("cmd-bar").classList.remove("hidden");
    $("btn-done").classList.add("hidden");
    syncCmdButtons();
    if (!taughtCmd && quizMode === "can1") {
      taughtCmd = true;
      showBubble("先用墨笔试试，再点化，把字送回家。");
    }
  }

  function beginBattleCmd(isLearn) {
    encounterLearn = !!isLearn;
    washReady = false;
    initChaos();
    clearFx();
    enterCmd();
  }

  function applyWash() {
    if (!washReady) return;
    washReady = false;
    const ans = currentAnswer();
    const btns = document.querySelectorAll(".opt[data-role='ans']");
    for (const btn of btns) {
      const v = btn.dataset.ans;
      if (v && v !== ans && !btn.classList.contains("hint-out") && btn.style.visibility !== "hidden") {
        btn.classList.add("hint-out");
        break;
      }
    }
  }

  function startDianhuaContent() {
    if (quizMode === "wall" || quizMode === "battle") return;
    if (!quizSpec) return;
    if (quizSpec.mode === "learn") {
      $("btn-hint").classList.add("hidden");
      $("quiz-timer").classList.add("hidden");
      let msg = sy01(quizSpec);
      if (quizSpec.id === "残5") msg += LINES["DH-SY-02"][1];
      if (quizSpec.id === "残6") msg += LINES["DH-SY-03"][1];
      showBubble(msg);
    } else {
      $("btn-hint").classList.remove("hidden");
      $("btn-hint").disabled = false;
      $("btn-hint").classList.remove("hint-out");
      showBubble("");
      if (age === "6-7") speak(quizSpec.qHtml.replace(/——？/g, "？").replace(/—/g, ""));
      startExamTimer();
    }
  }

  function beginDianhua() {
    if (cmdPhase === "anim" || actionLock) return;
    cmdPhase = "quiz";
    $("scene-quiz").classList.remove("cmd-mode");
    $("cmd-bar").classList.add("hidden");
    applyWash();
    startDianhuaContent();
  }

  function afterEncounter() {
    if (encounterLearn) refillInk();
    encounterLearn = false;
    cmdPhase = "off";
    actionLock = false;
    $("cmd-bar").classList.add("hidden");
    $("scene-quiz").classList.remove("cmd-mode", "shake");
    clearFx();
  }

  function handleWipe() {
    examTicking = false;
    quizLocked = true;
    actionLock = true;
    cmdPhase = "off";
    $("quiz-timer").classList.add("hidden");
    $("cmd-bar").classList.add("hidden");
    showBubble(LINES["DH-WQ-02"][1]);
    setTimeout(() => {
      qi = 3;
      renderQi("to3");
      KFAudio.sfx("SX-10");
      const tutu = frostMobs.find((m) => m.key === "tutu");
      if (tutu) player.x = Math.max(80, tutu.x - 90);
      player.vx = 0;
      afterEncounter();
      backToFrostWalk();
    }, 2000);
  }

  function battleKind() {
    if (quizSpec && quizSpec.kind === "fox") return "fox";
    if (quizSpec && quizSpec.kind === "tutu") return "tutu";
    return "can";
  }
  function battleTypo() {
    return (quizSpec && quizSpec.typo) || "xiang";
  }
  function monFrame(name) {
    const k = battleKind();
    const t = battleTypo();
    return images[k + "_" + name + "_" + t] || images[k + "_" + name + "_xiang"] || null;
  }
  function setXmFrame(name) {
    const el = $("quiz-xiaomo");
    if (!el) return;
    if (!name) {
      if (images.xiaomo_front) el.src = images.xiaomo_front.src;
      return;
    }
    const im = images["xm_" + name];
    if (im) el.src = im.src;
  }
  function setMonFrame(name) {
    const el = $("quiz-monster");
    const im = monFrame(name);
    if (el && im) el.src = im.src;
  }
  function hideProj() {
    const el = $("quiz-proj");
    if (!el) return;
    el.classList.add("hidden");
    el.classList.remove("fly");
  }
  function hideQuizFx() {
    const el = $("quiz-fx");
    if (!el) return;
    el.classList.add("hidden");
    el.removeAttribute("src");
  }
  function showQuizFx(kind, frame) {
    const el = $("quiz-fx");
    const im = images["fx_" + kind + "_" + frame];
    if (!el || !im) return;
    const k = battleKind();
    el.style.top = (k === "tutu" || k === "fox") ? "60%" : "50%";
    el.style.height = (k === "tutu") ? "44%" : "50%";
    el.src = im.src;
    el.classList.remove("hidden");
  }
  function typoOkImg() {
    const t = battleTypo();
    if (!t) return null;
    if (quizSpec && quizSpec.kind === "fox") return images["fox_front_ok_" + t] || images["fox_ok_" + t] || null;
    if (quizSpec && quizSpec.kind === "tutu") return images["tutu_front_ok_" + t] || images["tutu_ok_" + t] || null;
    if (String(quizMode).startsWith("精")) return images["elite_ok_" + t] || null;
    return images["canzizai_front_ok_" + t] || images["canzizai_ok_" + t] || null;
  }
  function applyTypoClean() {
    const mon = $("quiz-monster");
    const im = typoOkImg();
    if (mon && im) mon.src = im.src;
    if (mon) mon.classList.add("typo-clean");
  }
  function showFoxProj() {
    const el = $("quiz-proj");
    if (!el || battleKind() !== "fox") return;
    const t = battleTypo();
    const im = images["fox_proj_" + t] || images.fox_proj_xiang;
    if (!im) return;
    el.src = im.src;
    el.classList.remove("hidden", "fly");
    void el.offsetWidth;
    el.classList.add("fly");
  }
  function restoreQuizIdle() {
    const xm = $("quiz-xiaomo");
    const mon = $("quiz-monster");
    hideQuizFx();
    if (xm) {
      xm.classList.remove("swing", "hurt");
      if (images.xiaomo_front) xm.src = images.xiaomo_front.src;
    }
    if (mon) mon.classList.remove("hit", "flash", "lunge", "feint", "typo-mend", "typo-wash", "typo-clean");
    if (mon && quizSpec) {
      const typo = battleTypo();
      let spriteKind = "hero";
      if (quizSpec.kind === "fox") spriteKind = "foxfront";
      else if (quizSpec.kind === "tutu") spriteKind = "tutufront";
      else if (String(quizMode).startsWith("精")) spriteKind = "elite";
      const im = typoImg(spriteKind, typo);
      if (im) mon.src = im.src;
    }
    hideProj();
  }

  function playSkillStrike(kind, dmg) {
    const mon = $("quiz-monster");
    setXmFrame(kind + "_0");
    showQuizFx(kind, 0);
    if (kind === "moxi") mon.classList.add("typo-wash");
    if (kind === "buzi") mon.classList.add("typo-mend");
    setTimeout(() => {
      if (cmdPhase !== "anim") return;
      setXmFrame(kind + "_1");
      showQuizFx(kind, 1);
      if (monFrame("hit_0")) setMonFrame("hit_0");
      feel.pause = 0.09;
      feel.shake = 0.24;
      void mon.offsetWidth;
      mon.classList.add("hit", "flash");
      shakeQuiz();
      applyChaosHit(dmg);
      setTimeout(() => mon.classList.remove("flash"), 120);
    }, 240);
    setTimeout(() => {
      if (cmdPhase !== "anim") return;
      setXmFrame(kind + "_2");
      showQuizFx(kind, 2);
      if (monFrame("hit_1")) setMonFrame("hit_1");
      if (kind === "moxi") applyTypoClean();
    }, 520);
    setTimeout(() => {
      if (cmdPhase !== "anim") return;
      restoreQuizIdle();
      if (chaos <= 0) { actionLock = false; enterCmd(); }
      else enemyTurn();
    }, 880);
  }

  function playStrike(kind, dmg) {
    cmdPhase = "anim";
    actionLock = true;
    $("cmd-bar").classList.add("hidden");
    const xm = $("quiz-xiaomo");
    const mon = $("quiz-monster");
    xm.classList.remove("swing", "hurt");
    mon.classList.remove("hit", "flash", "lunge", "feint", "typo-mend", "typo-wash", "typo-clean");
    spawnFx(kind);
    KFAudio.sfx("SX-20");
    if ((kind === "buzi" || kind === "moxi") && images["xm_" + kind + "_0"]) {
      playSkillStrike(kind, dmg);
      return;
    }
    const hasFrames = !!(images.xm_atk_0 && monFrame("hit_0"));
    if (!hasFrames) {
      void xm.offsetWidth;
      xm.classList.add("swing");
      setTimeout(() => {
        if (cmdPhase !== "anim") return;
        feel.pause = 0.09;
        feel.shake = 0.24;
        void mon.offsetWidth;
        mon.classList.add("hit", "flash");
        shakeQuiz();
        applyChaosHit(dmg);
        setTimeout(() => mon.classList.remove("flash"), 120);
      }, 260);
      setTimeout(() => {
        if (cmdPhase !== "anim") return;
        xm.classList.remove("swing");
        if (chaos <= 0) { actionLock = false; enterCmd(); }
        else enemyTurn();
      }, 680);
      return;
    }
    setXmFrame("atk_0");
    setTimeout(() => {
      if (cmdPhase !== "anim") return;
      setXmFrame("atk_1");
      setMonFrame("hit_0");
      feel.pause = 0.09;
      feel.shake = 0.24;
      void mon.offsetWidth;
      mon.classList.add("hit", "flash");
      shakeQuiz();
      applyChaosHit(dmg);
      setTimeout(() => mon.classList.remove("flash"), 120);
    }, 180);
    setTimeout(() => {
      if (cmdPhase !== "anim") return;
      setXmFrame("atk_2");
      setMonFrame("hit_1");
    }, 400);
    setTimeout(() => {
      if (cmdPhase !== "anim") return;
      restoreQuizIdle();
      if (chaos <= 0) { actionLock = false; enterCmd(); }
      else enemyTurn();
    }, 620);
  }

  function enemyTurn(opts) {
    opts = opts || {};
    cmdPhase = "enemy";
    actionLock = true;
    const mon = $("quiz-monster");
    const xm = $("quiz-xiaomo");
    const exam = quizSpec && quizSpec.mode === "exam";
    const alreadyHit = !!opts.fromQuizFail;
    mon.classList.remove("lunge", "feint", "hit", "flash");
    xm.classList.remove("hurt", "swing");
    hideProj();
    KFAudio.sfx("SX-01");
    const hasFrames = !!monFrame("atk_0");
    if (hasFrames) setMonFrame("atk_0");
    else {
      void mon.offsetWidth;
      mon.classList.add(exam ? "lunge" : "feint");
    }
    setTimeout(() => {
      if (cmdPhase !== "enemy") return;
      if (hasFrames) setMonFrame("atk_1");
      if (battleKind() === "fox") showFoxProj();
    }, 200);
    setTimeout(() => {
      if (cmdPhase !== "enemy") return;
      mon.classList.remove("lunge", "feint");
      if (exam) {
        if (images.xm_hit_0) setXmFrame("hit_0");
        else {
          void xm.offsetWidth;
          xm.classList.add("hurt");
        }
        player.bump = 0.4;
        feel.pause = 0.07;
        feel.shake = 0.16;
        shakeQuiz();
        if (!alreadyHit) {
          const result = loseQi();
          if (result === "wipe") {
            hideProj();
            handleWipe();
            return;
          }
        }
        if (images.xm_hit_1) {
          setTimeout(() => { if (cmdPhase === "enemy") setXmFrame("hit_1"); }, 140);
          setTimeout(() => { if (cmdPhase === "enemy") setXmFrame("hit_2"); }, 280);
        }
      }
      setTimeout(() => {
        if (cmdPhase !== "enemy") return;
        restoreQuizIdle();
        actionLock = false;
        enterCmd();
      }, exam ? 440 : 200);
    }, 380);
  }

  function onCmdBrush() {
    if (cmdPhase !== "cmd" || actionLock) return;
    playStrike("brush", brushPow);
  }

  function onCmdSkill(id) {
    if (cmdPhase !== "cmd" || actionLock) return;
    if (id === "buzi") {
      if (!skillUnlock.buzi) { showBubble("先把精怪点化，也许能学会新本领。"); return; }
      if (ink < 1) { showBubble("墨水不够了"); return; }
      ink -= 1;
      renderInk("lose");
      playStrike("buzi", brushPow + 2);
      return;
    }
    if (id === "moxi") {
      if (!skillUnlock.moxi) { showBubble("先把精怪点化，也许能学会新本领。"); return; }
      if (ink < 2) { showBubble("墨水不够了"); return; }
      ink -= 2;
      renderInk("lose");
      washReady = true;
      playStrike("moxi", brushPow + 3 + (isTypoEnemy() ? 1 : 0));
    }
  }

  function showBubble(text, speakIt = true) {
    const el = $("bubble");
    if (!text) {
      el.classList.add("hidden");
      el.textContent = "";
      return;
    }
    el.textContent = text;
    el.classList.remove("hidden");
    el.classList.toggle("wide", text.length > 22);
    if (speakIt) speak(text);
  }

  function setOptions(list, correct) {
    const btns = document.querySelectorAll(".opt[data-role='ans']");
    list.forEach((text, i) => {
      const btn = btns[i];
      btn.textContent = text;
      btn.dataset.ans = text;
      btn.classList.remove("wrong", "hint-out");
      btn.style.visibility = "visible";
    });
  }

  function typoImg(kind, typo) {
    if (kind === "fox") return images[`fox_${typo}`] || images.fox_xiang || images.fox_hero;
    if (kind === "foxfront") return images[`fox_front_${typo}`] || images.fox_front_xiang || images.fox_front;
    if (kind === "tutu") return images[`tutu_${typo}`] || images.tutu_xiang || images.tutu_hero;
    if (kind === "tutufront") return images[`tutu_front_${typo}`] || images.tutu_front_xiang || images.tutu_front;
    if (kind === "elite") return images[`elite_${typo}`] || images.elite_hero;
    if (kind === "front") return images[`canzizai_front_${typo}`] || images.canzizai_front;
    return images[`canzizai_${typo}`] || images.canzizai_hero;
  }

  function frostFormOf(spec) {
    if (!spec || spec.mode === "learn") return "choice";
    if (spec.forceForm) return spec.forceForm;
    if (spec.formByAge && spec.formByAge[age]) return spec.formByAge[age];
    if (age === "8-9") return "fix";
    if (age === "10") return "order";
    return "choice";
  }

  function shuffle(list) {
    const a = list.slice();
    for (let i = a.length - 1; i > 0; i--) {
      const j = Math.floor(Math.random() * (i + 1));
      [a[i], a[j]] = [a[j], a[i]];
    }
    return a;
  }

  function renderOrder() {
    const slots = $("order-slots");
    const pool = $("order-pool");
    slots.innerHTML = "";
    pool.innerHTML = "";
    const labels = ["第一句", "第二句", "第三句", "第四句"];
    orderSlots.forEach((t, i) => {
      const el = document.createElement("button");
      el.type = "button";
      el.className = "order-slot" + (t ? " filled" : "");
      el.textContent = t || labels[i];
      el.addEventListener("click", () => {
        if (quizLocked || !t) return;
        orderSlots[i] = null;
        orderPool.push(t);
        renderOrder();
      });
      slots.appendChild(el);
    });
    orderPool.forEach((t, i) => {
      const el = document.createElement("button");
      el.type = "button";
      el.className = "order-tile";
      el.textContent = t;
      el.addEventListener("click", () => {
        if (quizLocked) return;
        const idx = orderSlots.findIndex((s) => !s);
        if (idx < 0) return;
        orderSlots[idx] = t;
        orderPool.splice(i, 1);
        renderOrder();
        if (orderSlots.every(Boolean)) checkOrder();
      });
      pool.appendChild(el);
    });
  }

  function checkOrder() {
    const got = orderSlots.join("");
    const want = (quizSpec.tiles || []).join("");
    if (got === want) {
      if (quizSpec && quizSpec.mode === "exam") {
        fastHit = examLimit > 0 && examLeft > examLimit * 0.5;
      }
      finishQuizSuccess();
    } else if (quizSpec && quizSpec.mode === "exam") {
      onExamFail();
      if (!quizLocked) {
        orderSlots = (quizSpec.tiles || []).map(() => null);
        orderPool = shuffle(quizSpec.tiles);
        renderOrder();
      }
    }
  }

  function currentAnswer() {
    if (!quizSpec) return "霜";
    if (quizForm === "fix") return quizSpec.fixAnswer;
    if (quizForm === "order") return (quizSpec.tiles || []).join("");
    return quizSpec.answer;
  }

  function currentReadLine() {
    return quizSpec ? quizSpec.full : LINES["DH-XT-04"][1];
  }

  /* ---------- scenes ---------- */
  function showOnly(id) {
    for (const s of ["loading", "scene-age", "scene-scroll", "walk-hud", "scene-quiz", "scene-door", "scene-end", "scene-map", "scene-review"]) {
      const el = $(s);
      if (!el) continue;
      el.classList.toggle("hidden", s !== id);
    }
    canvas.style.visibility = (id === "walk-hud") ? "visible" : "hidden";
    if (id !== "walk-hud") {
      $("qi-walk").classList.add("hidden");
      hideHomeAct();
    }
  }

  function hideHomeAct() {
    const btn = $("btn-home-act");
    if (!btn) return;
    btn.classList.add("hidden");
    btn.textContent = "";
    btn.dataset.act = "";
  }

  function showHomeAct(label, act) {
    const btn = $("btn-home-act");
    btn.textContent = label;
    btn.dataset.act = act;
    btn.classList.remove("hidden");
  }

  function gotoAge() {
    scene = "age";
    showOnly("scene-age");
  }

  function playScroll(list, onEnd, { skipDelay = 0 } = {}) {
    scrollList = list;
    scrollOnEnd = onEnd;
    scene = "scroll";
    scrollIndex = 0;
    scrollT = 0;
    skipReady = false;
    scrollPaused = false;
    showOnly("scene-scroll");
    KFAudio.duck(false);
    KFAudio.bgm("BG-07");
    $("pause-hint").classList.add("hidden");
    if (skipDelay > 0) $("btn-skip").classList.add("hidden");
    else $("btn-skip").classList.remove("hidden");
    applyScrollFrame();
    if (skipDelay > 0) {
      setTimeout(() => {
        if (scene === "scroll") {
          skipReady = true;
          $("btn-skip").classList.remove("hidden");
        }
      }, skipDelay);
    } else {
      skipReady = true;
    }
    if (scrollList[0] && scrollList[0].text) speak(scrollList[0].text);
  }

  function startScroll() {
    mapIntroSeen = false;
    homeSeen = { shi: false, dui: false };
    homeLit = { shi: false, dui: false };
    shelfPoems = { yonge: false, chunxiao: false, jingyesi: false };
    frostDone = { seg1: false, seg2: false, seg3: false };
    skillUnlock = { buzi: false, moxi: false };
    taughtCmd = false;
    pendingMoxi = false;
    flashSkill = { buzi: false, moxi: false };
    hideUnlock();
    brushPow = 2;
    ink = 3;
    playScroll(SCROLLS, startSchool, { skipDelay: 2000 });
  }

  function applyScrollFrame() {
    const sc = scrollList[scrollIndex];
    $("scroll-img").src = sc.src;
    $("scroll-img").classList.toggle("paused", scrollPaused);
    if (sc.text) $("scroll-sub").textContent = sc.text;
  }

  function nextScroll() {
    scrollIndex += 1;
    scrollT = 0;
    if (scrollIndex >= scrollList.length) {
      const done = scrollOnEnd;
      scrollOnEnd = null;
      if (done) done();
      return;
    }
    applyScrollFrame();
    if (scrollList[scrollIndex].text) speak(scrollList[scrollIndex].text);
  }

  function resetWorld() {
    worldW = SCHOOL_W;
    Object.assign(player, { x: 220, y: GROUND, vx: 0, vy: 0, facing: 1, onGround: true, bump: 0 });
    resetXmAnim();
    Object.assign(teacher, { x: 480, y: GROUND, vx: 0, vy: 0, facing: 1, onGround: true, phase: "intro", wait: 0 });
    Object.assign(cece, { x: 160, y: GROUND - 230, bob: 0 });
    Object.assign(monster, { x: BATTLE_X + 80, y: GROUND, visible: false, gone: false });
    camX = 0;
    wallDone = false;
    battleDone = false;
    gateDone = false;
    stallTime = 0;
    lastMoveAt = 0;
    said01 = false;
    said02 = false;
    said03at = 0;
    quizMode = null;
    quizSpec = null;
    quizLocked = false;
    followOpen = false;
    failCount = 0;
    hintUsed = false;
    examTicking = false;
    qi = 5;
    ink = 3;
    cmdPhase = "off";
    actionLock = false;
    washReady = false;
  }

  function startSchool() {
    try { window.speechSynthesis && window.speechSynthesis.cancel(); } catch (_) {}
    scene = "school";
    resetWorld();
    showOnly("walk-hud");
    KFAudio.duck(false);
    KFAudio.bgm("BG-01");
    canvas.style.visibility = "visible";
    $("qi-walk").classList.add("hidden");
    $("qi-walk").classList.remove("night");
    showWalkInk(false);
    meet = null;
    feel.look = 0;
    feel.particles = [];
    layoutCrumbs();
    setTimeout(() => {
      if (scene !== "school") return;
      said01 = true;
      teacher.phase = "lead";
      showSay("DH-XT-01", { hold: 3.2 });
    }, 400);
  }

  function openSchoolQuiz(mode) {
    quizMode = mode;
    quizSpec = null;
    quizLocked = false;
    followOpen = false;
    failCount = 0;
    examTicking = false;
    qi = 5;
    scene = "quiz";
    showOnly("scene-quiz");
    renderQi();
    $("btn-done").classList.add("hidden");
    $("btn-hint").classList.add("hidden");
    $("quiz-timer").classList.add("hidden");
    $("brush-glow").classList.add("hidden");
    $("dianhua").classList.add("hidden");
    $("dianhua").classList.remove("crit");
    $("scene-quiz").classList.toggle("battle", mode === "battle");
    KFAudio.duck(true);
    $("scene-quiz").classList.remove("long-opts", "exam", "fix-opts", "order-opts", "elite", "frost3", "boss");
    $("order-board").classList.add("hidden");
    quizForm = "choice";
    $("quiz-q").innerHTML = "床前明月光，<br>疑是地上——？";
    $("frost-char") ? null : 0;
    document.querySelector(".frost-char").textContent = "霜";
    setOptions(["霜", "箱", "双"], "霜");
    $("quiz-xiaomo").src = images.xiaomo_front.src;
    $("quiz-cece").src = images.cece_talk.src;
    renderInk();
    if (mode === "battle") {
      $("quiz-monster").src = images.canzizai_hero.src;
      $("quiz-monster").classList.remove("hidden");
      showBubble(LINES["DH-XT-07"][1]);
      setTimeout(() => {
        if (quizMode === "battle" && cmdPhase === "cmd") showBubble(LINES["DH-XT-08"][1]);
      }, 2200);
      beginBattleCmd(true);
    } else {
      $("quiz-monster").classList.add("hidden");
      $("cmd-bar").classList.add("hidden");
      $("scene-quiz").classList.remove("cmd-mode");
      cmdPhase = "quiz";
      showBubble(LINES["DH-XT-04"][1]);
      setTimeout(() => {
        if (quizMode === "wall" && !quizLocked) showBubble(LINES["DH-XT-05"][1]);
      }, 2800);
    }
  }

  function sy01(spec) {
    return `听好了：${spec.full}。正确答案是${spec.answer}。你来点出来，或者跟我读。`;
  }

  function startExamTimer() {
    examLimit = EXAM_TIME[age] || 12;
    examLeft = examLimit;
    examTicking = true;
    $("quiz-timer").classList.remove("hidden");
    renderTimer();
  }

  function renderTimer() {
    const el = $("quiz-timer");
    const n = Math.max(0, Math.ceil(examLeft));
    el.textContent = String(n);
    el.classList.toggle("urgent", examLeft > 0 && examLeft <= 3);
  }

  function openFrostQuiz(key) {
    const spec = FROST_Q[key];
    quizMode = key;
    quizSpec = spec;
    quizForm = frostFormOf(spec);
    quizLocked = false;
    followOpen = false;
    failCount = 0;
    hintUsed = false;
    fastHit = false;
    examTicking = false;
    scene = "quiz";
    showOnly("scene-quiz");
    renderQi();
    $("btn-done").classList.add("hidden");
    $("brush-glow").classList.add("hidden");
    $("dianhua").classList.add("hidden");
    $("dianhua").classList.remove("crit");
    $("scene-quiz").classList.add("battle");
    $("scene-quiz").classList.toggle("long-opts", quizForm === "choice");
    $("scene-quiz").classList.toggle("fix-opts", quizForm === "fix");
    $("scene-quiz").classList.toggle("order-opts", quizForm === "order");
    $("scene-quiz").classList.toggle("exam", spec.mode === "exam");
    $("scene-quiz").classList.toggle("elite", String(key).startsWith("精") || spec.kind === "fox");
    $("scene-quiz").classList.toggle("frost3", frostSeg === 3);
    $("scene-quiz").classList.toggle("boss", spec.kind === "tutu");
    if (spec.kind === "tutu") { KFAudio.duck(false); KFAudio.bgm("BG-06"); }
    else { KFAudio.bgm("BG-04"); KFAudio.duck(true); }
    $("order-board").classList.toggle("hidden", quizForm !== "order");
    if (quizForm === "fix") {
      $("quiz-q").innerHTML = spec.fixQ + "<div class=\"q-sub\">" + spec.fixSub + "</div>";
      setOptions(spec.fixOptions, spec.fixAnswer);
    } else if (quizForm === "order") {
      $("quiz-q").innerHTML = "把句子排好" + "<div class=\"q-sub\">" + (spec.orderStem || "") + "</div>";
      orderSlots = (spec.tiles || []).map(() => null);
      orderPool = shuffle(spec.tiles);
      renderOrder();
    } else {
      $("quiz-q").textContent = spec.qHtml;
      setOptions(spec.options, spec.answer);
    }
    const charEl = document.querySelector(".frost-char");
    if (charEl) charEl.textContent = spec.char || "";
    $("quiz-xiaomo").src = images.xiaomo_front.src;
    $("quiz-cece").src = images.cece_talk.src;
    const typo = spec.typo;
    let spriteKind = "hero";
    if (spec.kind === "fox") spriteKind = "foxfront";
    else if (spec.kind === "tutu") spriteKind = "tutufront";
    else if (String(key).startsWith("精")) spriteKind = "elite";
    $("quiz-monster").src = typoImg(spriteKind, typo).src;
    $("quiz-monster").classList.remove("hidden");
    renderInk();
    showBubble("");
    beginBattleCmd(spec.mode === "learn");
  }

  function isBossQuiz() {
    const id = (quizSpec && quizSpec.id) || quizMode || "";
    return String(id).charAt(0) === "涂";
  }

  function loseQi() {
    const next = qi - 1;
    if (isBossQuiz()) {
      qi = Math.max(0, next);
      renderQi("lose");
      KFAudio.sfx("SX-08");
      return qi <= 0 ? "wipe" : false;
    }
    if (quizSpec && quizSpec.mode === "exam" && next < 1) {
      qi = 1;
      renderQi("lose");
      KFAudio.sfx("SX-08");
      KFAudio.sfx("SX-11");
      showBubble(LINES["DH-WQ-01"][1]);
      return true;
    }
    qi = Math.max(0, next);
    renderQi("lose");
    KFAudio.sfx("SX-08");
    return false;
  }

  function onExamFail() {
    failCount += 1;
    KFAudio.sfx("SX-03");
    player.bump = 0.45;
    shakeMonster();
    const result = loseQi();
    if (result === "wipe") {
      handleWipe();
      return;
    }
    if (isBossQuiz()) {
      showBubble(LINES["DH-SY-04"][1]);
      if (quizForm === "order") {
        orderSlots = (quizSpec.tiles || []).map(() => null);
        orderPool = shuffle(quizSpec.tiles);
        renderOrder();
      }
      examTicking = false;
      $("quiz-timer").classList.add("hidden");
      enemyTurn({ fromQuizFail: true });
      return;
    }
    if (failCount === 1) {
      showBubble(LINES["DH-SY-04"][1]);
      examTicking = false;
      $("quiz-timer").classList.add("hidden");
      enemyTurn({ fromQuizFail: true });
      return;
    }
    // second fail: already -1, then reveal and 点化
    const spec = quizSpec;
    const line = `没关系。正确答案是${spec.answer}。我们一起再读一遍，然后把它送回家。`;
    showBubble(line);
    examTicking = false;
    $("quiz-timer").classList.add("hidden");
    quizLocked = true;
    setTimeout(() => {
      speak(spec.full);
      setTimeout(() => finishQuizSuccess({ auto: true }), 2200);
    }, 1600);
  }

  function useHint() {
    if (!quizSpec || quizSpec.mode !== "exam" || hintUsed || quizLocked) return;
    hintUsed = true;
    KFAudio.sfx("SX-19");
    $("btn-hint").classList.add("hidden");
    if (quizForm === "order") {
      const first = quizSpec.tiles[0];
      showBubble(`第一句是：${first}。`);
      if (orderSlots[0] && orderSlots[0] !== first) orderPool.push(orderSlots[0]);
      const pi = orderPool.indexOf(first);
      if (pi >= 0) orderPool.splice(pi, 1);
      else {
        const si = orderSlots.indexOf(first);
        if (si >= 0) orderSlots[si] = null;
      }
      orderSlots[0] = first;
      renderOrder();
      return;
    }
    if (quizForm === "fix") {
      showBubble(`不是「${quizSpec.fixExclude}」。再看一看。`);
      document.querySelectorAll(".opt[data-role='ans']").forEach((btn) => {
        if (btn.dataset.ans === quizSpec.fixExclude) btn.classList.add("hint-out");
      });
      return;
    }
    if (quizSpec.id === "精1-1" || quizSpec.id === "精2-1" || quizSpec.id === "精2-3") {
      showBubble(`我帮你看一个字：${quizSpec.hintChar}。`);
    } else {
      showBubble(`不是${quizSpec.hintExclude}。再看一看。`);
      document.querySelectorAll(".opt[data-role='ans']").forEach((btn) => {
        if (btn.dataset.ans === quizSpec.hintExclude) btn.classList.add("hint-out");
      });
    }
  }

  function finishQuizSuccess(opts = {}) {
    quizLocked = true;
    examTicking = false;
    $("btn-done").classList.add("hidden");
    $("btn-hint").classList.add("hidden");
    $("quiz-timer").classList.add("hidden");
    const crit = !opts.auto && (followOpen || fastHit);
    if (followOpen && !opts.auto) showBubble(LINES["DH-GD-02"][1]);
    $("dianhua").classList.toggle("crit", !!crit);
    if (opts.auto) KFAudio.sfx("SX-07");
    else KFAudio.sfx("SX-02");
    KFAudio.sfx(crit ? "SX-05" : "SX-04");
    celebrateQuiz(!!crit);
    const beat = 1800;
    if (quizMode === "wall") {
      $("brush-glow").classList.remove("hidden");
      KFAudio.sfx("SX-20");
      setTimeout(() => {
        wallDone = true;
        teacher.phase = "toBattle";
        afterEncounter();
        scene = "school";
        showOnly("walk-hud");
        canvas.style.visibility = "visible";
      }, beat);
      return;
    }
    if (quizMode === "battle") {
      $("dianhua").classList.remove("hidden");
      setTimeout(() => {
        monster.gone = true;
        battleDone = true;
        afterEncounter();
        scene = "school";
        showOnly("walk-hud");
        canvas.style.visibility = "visible";
        player.vy = -340;
        player.onGround = false;
        player.jumpCut = true;
        teacher.phase = "afterBattle";
        showSay("DH-XT-09", {
          waitClick: true,
          onEnd: () => { teacher.phase = "toGate"; },
        });
      }, beat);
      return;
    }
    // frost
    $("dianhua").classList.remove("hidden");
    setTimeout(() => advanceFrostQuiz(), beat);
  }

  function backToFrostWalk() {
    afterEncounter();
    scene = "frost";
    showOnly("walk-hud");
    $("qi-walk").classList.add("hidden");
    showWalkInk(false, true);
    renderQi();
    renderInk();
    canvas.style.visibility = "visible";
    KFAudio.duck(false);
    KFAudio.bgm("BG-04");
    player.vy = -340;
    player.onGround = false;
    player.jumpCut = true;
    spawnFx("inkFly");
  }

  function nextTutuKey(cur) {
    if (cur === "涂1") return "涂2";
    if (cur === "涂2") {
      if (age === "10") return "涂3-10";
      if (age === "8-9") return "涂3a";
      return "涂3-1";
    }
    if (cur === "涂3-1") return "涂3-2";
    if (cur === "涂3-2") return "涂3-3";
    if (cur === "涂3-3") return "涂3-4";
    if (cur === "涂3a") return "涂3b";
    return null;
  }

  function finishTutu() {
    const mob = frostMobs.find((m) => m.key === "tutu");
    if (mob) mob.done = true;
    frostDone.seg1 = true;
    frostDone.seg2 = true;
    frostDone.seg3 = true;
    shelfPoems.yonge = true;
    shelfPoems.chunxiao = true;
    pendingMoxi = true;
    brushPow = 3;
    refillInk();
    afterEncounter();
    flyHome("shi");
  }

  function advanceFrostQuiz() {
    if (quizMode === "can1" || quizMode === "can2" || quizMode === "can3" || quizMode === "can4" || quizMode === "can5" || quizMode === "can6") {
      const mob = frostMobs.find((m) => m.key === quizMode);
      if (mob) mob.done = true;
      backToFrostWalk();
      return;
    }
    if (quizMode === "精1-1") { openFrostQuiz("精1-2"); return; }
    if (quizMode === "精2-1") { openFrostQuiz("精2-2"); return; }
    if (quizMode === "精2-2") { openFrostQuiz("精2-3"); return; }
    if (quizMode === "精1-2" || quizMode === "精2-3") {
      const ek = quizMode === "精2-3" ? "elite2" : "elite";
      const mob = frostMobs.find((m) => m.key === ek);
      if (mob) mob.done = true;
      qi = 5;
      renderQi("fill");
      refillInk();
      KFAudio.sfx("SX-09");
      afterEncounter();
      endFrost();
      return;
    }
    if (quizMode === "狐1") { openFrostQuiz("狐2"); return; }
    if (quizMode === "狐2" || quizMode === "狐10") {
      const mob = frostMobs.find((m) => m.key === "fox");
      if (mob) mob.done = true;
      const tutu = frostMobs.find((m) => m.key === "tutu");
      if (tutu) { tutu.locked = false; tutu.typo = "xiang"; }
      qi = 5;
      renderQi("fill");
      refillInk();
      KFAudio.sfx("SX-09");
      tutuKey = "涂1";
      backToFrostWalk();
      grantSkill("buzi", "这是补字诀。缺的那一笔，用墨补上。");
      return;
    }
    if (String(quizMode).charAt(0) === "涂") {
      const next = nextTutuKey(quizMode);
      if (!next) {
        finishTutu();
        return;
      }
      tutuKey = next;
      const tutu = frostMobs.find((m) => m.key === "tutu");
      if (tutu && FROST_Q[next]) tutu.typo = FROST_Q[next].typo;
      openFrostQuiz(next);
    }
  }

  function offerPathDoor(kind) {
    pendingDoor = kind;
    scene = "door";
    try { window.speechSynthesis && window.speechSynthesis.cancel(); } catch (_) {}
    if (kind === "tag") {
      $("door-title").textContent = "标签小径";
      $("door-body").textContent = "林间的路亮着。";
      $("btn-enter-door").textContent = "进标签小径";
    } else {
      $("door-title").textContent = "霜月小径";
      $("door-body").textContent = "阁门外，小径在雾里亮起来了。";
      $("btn-enter-door").textContent = "进霜月小径";
    }
    showOnly("scene-door");
  }

  function offerFrostDoor() {
    offerPathDoor("frost");
  }

  function enterPendingDoor() {
    const kind = pendingDoor;
    pendingDoor = null;
    KFAudio.sfx("SX-14");
    if (kind === "tag") startTagPath();
    else if (kind === "frost") {
      startFrost(1);
    }
  }

  function startFrost(seg) {
    try { window.speechSynthesis && window.speechSynthesis.cancel(); } catch (_) {}
    frostSeg = seg === 3 ? 3 : seg === 2 ? 2 : 1;
    frostMobs = frostSeg === 3 ? frostMobs3 : frostSeg === 2 ? frostMobs2 : frostMobs1;
    scene = "frost";
    worldW = frostSeg === 3 ? FROST3_W : FROST_W;
    qi = 5;
    ink = 3;
    eliteStep = 0;
    tutuKey = "涂1";
    frostMobs.forEach((m) => {
      m.done = false;
      if (m.key === "tutu") { m.locked = true; m.typo = "xiang"; }
    });
    Object.assign(player, { x: frostSeg === 3 ? 80 : 100, y: GROUND, vx: 0, vy: 0, facing: 1, onGround: true, bump: 0 });
    resetXmAnim();
    Object.assign(cece, { x: 160, y: GROUND - 230, bob: 0 });
    camX = 0;
    lastMoveAt = 0;
    quizMode = null;
    quizSpec = null;
    quizLocked = false;
    showOnly("walk-hud");
    $("qi-walk").classList.add("hidden");
    $("qi-walk").classList.add("night");
    showWalkInk(false, true);
    renderQi("fill");
    renderInk("fill");
    KFAudio.duck(false);
    KFAudio.bgm("BG-04");
    canvas.style.visibility = "visible";
    meet = null;
    feel.look = 0;
    feel.particles = [];
    layoutCrumbs();
  }

  function endFrost() {
    try { window.speechSynthesis && window.speechSynthesis.cancel(); } catch (_) {}
    if (frostSeg === 1) {
      frostDone.seg1 = true;
      startFrost(2);
      return;
    }
    if (frostSeg === 2) {
      frostDone.seg2 = true;
      startFrost(3);
      return;
    }
    frostDone.seg1 = true;
    frostDone.seg2 = true;
    frostDone.seg3 = true;
    shelfPoems.yonge = true;
    shelfPoems.chunxiao = true;
    pendingMoxi = true;
    brushPow = 3;
    refillInk();
    afterEncounter();
    flyHome("shi");
  }

  function flyHome(kind, opts) {
    if (kind === "shi") shelfPoems.jingyesi = true;
    homeLit[kind] = true;
    const land = () => {
      startHome(kind, opts || { x: 500 });
      if (kind === "shi") reviewPoem = "jingyesi";
      openReview();
      if (pendingMoxi) {
        pendingMoxi = false;
        grantSkill("moxi", "这是墨洗。错的字，用墨潮冲掉。");
      }
    };
    if (kind === "shi") playScroll(FLY_SHI_SCROLLS, land, { skipDelay: 0 });
    else land();
  }

  function startMapIntro() {
    keys.left = keys.right = keys.jump = false;
    if (mapIntroSeen) startMap();
    else playScroll(MAP_SCROLLS, () => { mapIntroSeen = true; startMap(); }, { skipDelay: 0 });
  }

  function startMap() {
    try { window.speechSynthesis && window.speechSynthesis.cancel(); } catch (_) {}
    scene = "map";
    keys.left = keys.right = keys.jump = false;
    hideMapSay();
    showOnly("scene-map");
    KFAudio.duck(false);
    KFAudio.bgm("BG-02");
  }

  function hideMapSay() {
    $("map-say").classList.add("hidden");
  }

  function showMapSay(id) {
    const line = LINES[id];
    if (!line) return;
    $("map-say-name").textContent = line[0];
    $("map-say-text").textContent = line[1];
    $("map-say").classList.remove("hidden");
    speak(line[1]);
  }

  function onMapSpot(spot) {
    if (spot === "fog") { KFAudio.sfx("SX-16"); showMapSay("DH-DT-01"); return; }
    if (spot === "origin") { KFAudio.sfx("SX-16"); showMapSay("DH-DT-02"); return; }
    hideMapSay();
    KFAudio.sfx("SX-15");
    if (spot === "school") visitSchool();
    else if (spot === "shi") enterHome("shi");
    else if (spot === "dui") enterHome("dui");
  }

  function enterHome(kind) {
    if (!homeSeen[kind]) {
      const list = kind === "dui" ? HOME_DUI_SCROLLS : HOME_SHI_SCROLLS;
      playScroll(list, () => {
        homeSeen[kind] = true;
        startHome(kind, { x: 620 });
      }, { skipDelay: 0 });
      return;
    }
    startHome(kind, { x: 620 });
  }

  function startHome(kind, opts) {
    try { window.speechSynthesis && window.speechSynthesis.cancel(); } catch (_) {}
    homeKind = kind === "dui" ? "dui" : "shi";
    scene = "home";
    crumbs = [];
    meet = null;
    feel.particles = [];
    feel.look = 0;
    worldW = HOME_W;
    const x = (opts && opts.x) != null ? opts.x : 620;
    Object.assign(player, { x, y: GROUND, vx: 0, vy: 0, facing: 1, onGround: true, bump: 0 });
    resetXmAnim();
    Object.assign(cece, { x: x - 80, y: GROUND - 230, bob: 0 });
    camX = Math.max(0, Math.min(worldW - W, player.x - 420));
    lastMoveAt = 0;
    quizMode = null;
    showOnly("walk-hud");
    $("qi-walk").classList.add("hidden");
    showWalkInk(false);
    canvas.style.visibility = "visible";
    KFAudio.duck(false);
    KFAudio.bgm("BG-03");
  }

  function visitSchool() {
    try { window.speechSynthesis && window.speechSynthesis.cancel(); } catch (_) {}
    scene = "school";
    worldW = SCHOOL_W;
    Object.assign(player, { x: GATE_X - 280, y: GROUND, vx: 0, vy: 0, facing: -1, onGround: true, bump: 0 });
    resetXmAnim();
    Object.assign(teacher, { x: GATE_X - 40, y: GROUND, vx: 0, vy: 0, facing: -1, onGround: true, phase: "atGate", wait: 0 });
    Object.assign(cece, { x: player.x - 80, y: GROUND - 230, bob: 0 });
    camX = Math.max(0, Math.min(worldW - W, player.x - 420));
    lastMoveAt = 0;
    showOnly("walk-hud");
    $("qi-walk").classList.add("hidden");
    showWalkInk(false);
    canvas.style.visibility = "visible";
    KFAudio.duck(false);
    KFAudio.bgm("BG-01");
  }

  function startTagPath() {
    try { window.speechSynthesis && window.speechSynthesis.cancel(); } catch (_) {}
    scene = "tag";
    worldW = TAG_W;
    Object.assign(player, { x: 240, y: GROUND, vx: 0, vy: 0, facing: 1, onGround: true, bump: 0 });
    resetXmAnim();
    Object.assign(cece, { x: 160, y: GROUND - 230, bob: 0 });
    camX = 0;
    lastMoveAt = 0;
    showOnly("walk-hud");
    $("qi-walk").classList.add("hidden");
    showWalkInk(false);
    canvas.style.visibility = "visible";
    KFAudio.duck(false);
    KFAudio.bgm("BG-05");
  }

  function updateHome(dt) {
    walkAxis(dt);
    if (homeKind === "shi") {
      if (player.x < 400) showHomeAct("回地图", "map");
      else if (player.x > 900) showHomeAct("进霜月小径", "frost");
      else if (hasShelfPoems() && player.x >= 400 && player.x <= 620) showHomeAct("看看", "review");
      else hideHomeAct();
    } else {
      if (player.x < 300) showHomeAct("回地图", "map");
      else if (player.x > 720) showHomeAct("进标签小径", "tag");
      else hideHomeAct();
    }
  }

  function updateTag(dt) {
    walkAxis(dt);
    if (player.x < 280) showHomeAct("回家园", "home");
    else hideHomeAct();
  }

  function onHomeAct() {
    const act = $("btn-home-act").dataset.act;
    hideHomeAct();
    if (act === "map") { KFAudio.sfx("SX-17"); startMap(); }
    else if (act === "frost") offerPathDoor("frost");
    else if (act === "tag") offerPathDoor("tag");
    else if (act === "home") startHome("dui", { x: 1500 });
    else if (act === "review") openReview();
  }

  const POEMS = {
    yonge: { title: "《咏鹅》", lines: ["鹅，鹅，鹅", "曲项向天歌", "白毛浮绿水", "红掌拨清波"] },
    chunxiao: { title: "《春晓》", lines: ["春眠不觉晓", "处处闻啼鸟", "夜来风雨声", "花落知多少"] },
    jingyesi: { title: "《静夜思》", lines: ["床前明月光", "疑是地上霜", "举头望明月", "低头思故乡"] },
  };
  const SHI_LINES = POEMS.jingyesi.lines;

  function collectedPoems() {
    return ["yonge", "chunxiao", "jingyesi"].filter((k) => shelfPoems[k]);
  }
  function hasShelfPoems() {
    return collectedPoems().length > 0;
  }
  function currentReviewLines() {
    return (POEMS[reviewPoem] && POEMS[reviewPoem].lines) || SHI_LINES;
  }

  function renderReview(key) {
    const keys = collectedPoems();
    reviewPoem = keys.includes(key) ? key : (keys[0] || "yonge");
    const poem = POEMS[reviewPoem];
    $("review-title").textContent = poem.title;
    const box = $("review-lines");
    box.innerHTML = poem.lines.map((t, i) => `<button type="button" data-line="${i}">${t}</button>`).join("");
    box.querySelectorAll("button").forEach((btn) => {
      btn.addEventListener("click", () => speak(poem.lines[Number(btn.dataset.line)] || btn.textContent));
    });
    const tabs = $("review-poems");
    if (keys.length > 1) {
      tabs.classList.remove("hidden");
      tabs.innerHTML = keys.map((k) =>
        `<button type="button" data-poem="${k}" class="${k === reviewPoem ? "on" : ""}">${POEMS[k].title}</button>`
      ).join("");
      tabs.querySelectorAll("button").forEach((btn) => {
        btn.addEventListener("click", () => renderReview(btn.dataset.poem));
      });
    } else {
      tabs.classList.add("hidden");
      tabs.innerHTML = "";
    }
    $("btn-review-done").classList.add("hidden");
  }

  function renderLookStats() {
    const el = $("review-stats");
    if (!el) return;
    refillInk();
    el.textContent = "笔力 " + brushPow + "　护墨 " + inkGuard;
  }

  function openReview() {
    if (homeKind === "dui") {
      if (!homeLit.dui) return;
      scene = "review";
      $("review-title").textContent = "词牌";
      $("review-poems").classList.add("hidden");
      $("btn-review-done").classList.add("hidden");
      renderLookStats();
      showOnly("scene-review");
      KFAudio.sfx("SX-18");
      KFAudio.bgm("BG-03");
      speak(LINES["DH-FY-02"][1]);
      return;
    }
    if (!hasShelfPoems()) return;
    scene = "review";
    const keys = collectedPoems();
    const first = keys.includes(reviewPoem) ? reviewPoem : keys[0];
    renderReview(first);
    renderLookStats();
    showOnly("scene-review");
    KFAudio.sfx("SX-18");
    KFAudio.bgm("BG-03");
    if (first === "jingyesi") speak(LINES["DH-FY-01"][1]);
  }

  function showBubbleReview(text) {
    // review has no bubble; speak only
  }

  function closeReview() {
    speak(LINES["DH-FY-04"][1]);
    startHome(homeKind, { x: 820 });
  }

  /* ---------- input ---------- */
  function bindInput() {
    const down = (k) => { keys[k] = true; };
    const up = (k) => { keys[k] = false; };
    window.addEventListener("keydown", (e) => {
      if (cmdPhase !== "off") return;
      if (["ArrowLeft", "a", "A"].includes(e.key)) { down("left"); e.preventDefault(); }
      if (["ArrowRight", "d", "D"].includes(e.key)) { down("right"); e.preventDefault(); }
      if ([" ", "ArrowUp", "w", "W"].includes(e.key)) { down("jump"); e.preventDefault(); }
    });
    window.addEventListener("keyup", (e) => {
      if (["ArrowLeft", "a", "A"].includes(e.key)) up("left");
      if (["ArrowRight", "d", "D"].includes(e.key)) up("right");
      if ([" ", "ArrowUp", "w", "W"].includes(e.key)) up("jump");
    });

    const base = $("joy-base");
    const knob = $("joy-knob");
    const center = () => {
      const r = base.getBoundingClientRect();
      return { x: r.left + r.width / 2, y: r.top + r.height / 2, r: r.width / 2 };
    };
    const setJoy = (cx, cy, px, py) => {
      const dx = px - cx, dy = py - cy;
      const max = 56, dead = 22;
      const len = Math.hypot(dx, dy) || 0;
      const clampLen = Math.min(len, max);
      const k = clampLen / (len || 1);
      const ox = dx * k, oy = dy * k;
      knob.style.left = 46 + ox + "px";
      knob.style.top = 46 + oy + "px";
      if (len < dead) joy.x = 0;
      else {
        const mag = (clampLen - dead) / (max - dead);
        joy.x = (dx / len) * mag;
      }
    };
    const startJoy = (e) => {
      if (cmdPhase !== "off") return;
      const t = e.changedTouches ? e.changedTouches[0] : e;
      joy.active = true;
      joy.id = t.pointerId ?? t.identifier ?? "mouse";
      try { e.currentTarget.setPointerCapture && e.currentTarget.setPointerCapture(t.pointerId); } catch (_) {}
      const c = center();
      setJoy(c.x, c.y, t.clientX, t.clientY);
      e.preventDefault();
    };
    const moveJoy = (e) => {
      if (!joy.active) return;
      const list = e.changedTouches ? [...e.changedTouches] : [e];
      const t = list.find((p) => (p.identifier ?? "mouse") === joy.id) || list[0];
      if (!t) return;
      const c = center();
      setJoy(c.x, c.y, t.clientX, t.clientY);
      e.preventDefault();
    };
    const endJoy = (e) => {
      if (!joy.active) return;
      const pid = e && (e.pointerId ?? (e.changedTouches && e.changedTouches[0] && e.changedTouches[0].identifier) ?? "mouse");
      if (pid !== "mouse" && joy.id != null && pid !== joy.id) return;
      joy.active = false;
      joy.x = 0;
      joy.id = null;
      knob.style.left = "46px";
      knob.style.top = "46px";
    };
    base.addEventListener("pointerdown", startJoy);
    window.addEventListener("pointermove", moveJoy);
    window.addEventListener("pointerup", endJoy);
    window.addEventListener("pointercancel", endJoy);
    $("btn-jump").addEventListener("pointerdown", (e) => {
      if (cmdPhase !== "off") return;
      keys.jump = true;
      e.preventDefault();
      e.stopPropagation();
    });
    $("btn-jump").addEventListener("pointerup", (e) => { keys.jump = false; e.stopPropagation(); });
    $("btn-jump").addEventListener("pointercancel", () => { keys.jump = false; });

    const skillGet = $("skill-get");
    if (skillGet) skillGet.addEventListener("pointerdown", (e) => { hideUnlock(); e.preventDefault(); });

    document.querySelectorAll(".age-hot").forEach((btn) => {
      btn.addEventListener("click", () => {
        KFAudio.unlock();
        KFAudio.sfx("SX-01");
        age = btn.dataset.age;
        startScroll();
      });
    });

    $("scene-scroll").addEventListener("click", (e) => {
      if (e.target.id === "btn-skip") return;
      if (scene !== "scroll") return;
      scrollPaused = !scrollPaused;
      $("scroll-img").classList.toggle("paused", scrollPaused);
      $("pause-hint").classList.toggle("hidden", !scrollPaused);
      KFAudio.sfx("SX-13");
    });
    $("btn-skip").addEventListener("click", (e) => {
      e.stopPropagation();
      if (!skipReady) return;
      KFAudio.sfx("SX-12");
      try { window.speechSynthesis && window.speechSynthesis.cancel(); } catch (_) {}
      const done = scrollOnEnd;
      scrollOnEnd = null;
      if (typeof done === "function") done();
    });

    document.querySelectorAll(".opt[data-role='ans']").forEach((btn) => {
      btn.addEventListener("click", () => {
        if (scene !== "quiz" || quizLocked || cmdPhase !== "quiz") return;
        if (btn.dataset.ans === currentAnswer()) {
          if (quizSpec && quizSpec.mode === "exam") {
            fastHit = examLimit > 0 && examLeft > examLimit * 0.5;
          }
          finishQuizSuccess();
        } else if (quizSpec && quizSpec.mode === "exam") {
          btn.classList.remove("wrong");
          void btn.offsetWidth;
          btn.classList.add("wrong");
          softKnock();
          onExamFail();
        } else if (quizSpec && quizSpec.mode === "learn") {
          btn.classList.remove("wrong");
          void btn.offsetWidth;
          btn.classList.add("wrong");
          softKnock();
          KFAudio.sfx("SX-03");
          shakeMonster();
          if (quizMode !== "wall") {
            player.bump = 0.35;
            enemyTurn();
          } else {
            showBubble(sy01(quizSpec));
          }
        } else {
          btn.classList.remove("wrong");
          void btn.offsetWidth;
          btn.classList.add("wrong");
          softKnock();
          KFAudio.sfx("SX-03");
          shakeMonster();
          if (quizMode === "battle") {
            player.bump = 0.35;
            enemyTurn();
          } else {
            showBubble(LINES["DH-XT-06"][1]);
          }
        }
      });
    });

    $("btn-cmd-brush").addEventListener("click", () => onCmdBrush());
    $("btn-cmd-buzi").addEventListener("click", () => onCmdSkill("buzi"));
    $("btn-cmd-moxi").addEventListener("click", () => onCmdSkill("moxi"));
    $("btn-cmd-dian").addEventListener("click", () => beginDianhua());

    $("btn-read").addEventListener("click", () => {
      if (scene !== "quiz" || quizLocked || cmdPhase !== "quiz") return;
      KFAudio.sfx("SX-01");
      followOpen = true;
      showBubble(LINES["DH-GD-01"][1], false);
      speak(LINES["DH-GD-01"][1] + "。" + currentReadLine());
      $("btn-done").classList.remove("hidden");
    });
    $("btn-done").addEventListener("click", () => {
      if (scene !== "quiz" || quizLocked || cmdPhase !== "quiz" || !followOpen) return;
      KFAudio.sfx("SX-01");
      if (quizSpec && quizSpec.mode === "exam") {
        fastHit = examLimit > 0 && examLeft > examLimit * 0.5;
      }
      finishQuizSuccess();
    });
    $("btn-hint").addEventListener("click", () => {
      if (cmdPhase !== "quiz") return;
      useHint();
    });
    $("btn-enter-door").addEventListener("click", () => enterPendingDoor());
    $("btn-door-back").addEventListener("click", () => {
      if (homeKind) startHome(homeKind, { x: homeKind === "dui" ? 1500 : 1500 });
      else startMap();
    });
    $("btn-home-act").addEventListener("click", () => onHomeAct());
    document.querySelectorAll(".map-hot").forEach((btn) => {
      btn.addEventListener("click", () => onMapSpot(btn.dataset.spot));
    });
    $("map-say").addEventListener("click", () => hideMapSay());
    $("review-lines").addEventListener("click", (e) => {
      const btn = e.target.closest("button");
      if (!btn || scene !== "review") return;
      const lines = currentReviewLines();
      speak(lines[Number(btn.dataset.line)] || btn.textContent);
    });
    $("btn-review-all").addEventListener("click", () => speak(currentReviewLines().join("，")));
    $("btn-review-read").addEventListener("click", () => {
      const lines = currentReviewLines();
      speak(LINES["DH-FY-03"][1] + "。" + (lines[0] || ""));
      $("btn-review-done").classList.remove("hidden");
    });
    $("btn-review-done").addEventListener("click", () => closeReview());
    $("btn-review-close").addEventListener("click", () => closeReview());

    $("btn-replay").addEventListener("click", () => {
      age = null;
      gotoAge();
    });

    document.addEventListener("contextmenu", (e) => e.preventDefault());
  }

  /* ---------- physics ---------- */
  function solids() {
    const list = [];
    if (scene === "school") list.push(ROCK);
    if (scene === "frost" && frostSeg === 1) list.push(FROST_ROCK);
    const led = scrapLedge();
    if (led) list.push(led);
    return list;
  }

  function activeRock() {
    return solids()[0] || null;
  }

  function groundAt(x) {
    if (scene === "school" && x > STREAM_L + 20 && x < STREAM_R - 20) return STREAM_BOTTOM;
    return GROUND;
  }

  function solidRock(px, py, pw, ph) {
    const left = px, right = px + pw, feet = py, head = py - ph;
    let best = null;
    for (const r of solids()) {
      if (right > r.x && left < r.x + r.w) {
        if (feet >= GROUND - r.h && feet <= GROUND + 8 && head < GROUND - r.h) {
          const y = GROUND - r.h;
          if (best == null || y < best) best = y;
        }
      }
    }
    return best;
  }

  function stepActor(a, dt, ax) {
    a.vy += 2400 * dt;
    a.vx = ax;
    a.x += a.vx * dt;
    a.y += a.vy * dt;
    if (a.vx > 20) a.facing = 1;
    if (a.vx < -20) a.facing = -1;

    const rockY = solidRock(a.x - 30, a.y, 60, a === player ? a.h : 200);
    const g = rockY != null && a.vy >= 0 ? rockY : groundAt(a.x);
    const wasGround = a.onGround;
    if (a.y >= g && a.vy >= 0) {
      const landed = !wasGround;
      a.y = g;
      a.vy = 0;
      a.onGround = true;
      if (a === player) a.coyote = 0.09;
      if (landed && a === player) {
        KFAudio.sfx("SX-22");
        feel.squash = 0.76;
        feel.stretch = 1.18;
        feel.landLag = 0.1;
        spawnLandDust(a.x);
      }
    } else {
      a.onGround = false;
      if (a === player) a.coyote = Math.max(0, (a.coyote || 0) - dt);
    }
    if (scene === "school" && a === player && a.y >= STREAM_BOTTOM - 2 && a.x > STREAM_L && a.x < STREAM_R) {
      a.x = STREAM_L - 30;
      a.y = GROUND;
      a.vy = 0;
      a.vx = 0;
    }
    a.x = Math.max(80, Math.min(worldW - 80, a.x));
  }

  function jumpActor(a, power) {
    const coyote = a === player && (a.coyote || 0) > 0;
    if (a.onGround || coyote) {
      a.vy = power;
      a.onGround = false;
      a.coyote = 0;
      if (a === player) {
        a.jumpCut = false;
        KFAudio.sfx("SX-21");
        feel.squash = 1.14;
        feel.stretch = 0.86;
      }
    }
  }

  function dustTint() {
    if (scene === "frost") return frostSeg === 3 ? "rgba(210,220,255,.7)" : "rgba(230,236,248,.7)";
    if (scene === "home") return "rgba(90,70,45,.5)";
    return "rgba(40,32,24,.55)";
  }

  function spawnLandDust(x, n, power) {
    n = n || 8;
    power = power || 1;
    for (let i = 0; i < n; i++) {
      feel.dust.push({
        x: x + (Math.random() - 0.5) * 44,
        y: (player.y || GROUND) - 4,
        vx: (Math.random() - 0.5) * 160 * power,
        vy: (-50 - Math.random() * 60) * power,
        life: 0.3 + Math.random() * 0.16,
        r: 4 + Math.random() * 5,
        ink: true,
      });
    }
  }

  function updateFeel(dt) {
    if (feel.pause > 0) feel.pause = Math.max(0, feel.pause - dt);
    if (feel.shake > 0) feel.shake = Math.max(0, feel.shake - dt * 1.8);
    if (feel.landLag > 0) feel.landLag = Math.max(0, feel.landLag - dt);
    if (feel.skid > 0) feel.skid = Math.max(0, feel.skid - dt);
    if (feel.ceceFlip > 0) feel.ceceFlip = Math.max(0, feel.ceceFlip - dt);
    feel.squash += (1 - feel.squash) * Math.min(1, dt * 14);
    feel.stretch += (1 - feel.stretch) * Math.min(1, dt * 14);
    for (const d of feel.dust) {
      d.life -= dt;
      d.x += d.vx * dt;
      d.y += d.vy * dt;
      d.vy += 420 * dt;
    }
    feel.dust = feel.dust.filter((d) => d.life > 0);
    updateEnv(dt);
  }

  function applyFeelCam() {
    if (feel.shake <= 0) return;
    const a = feel.shake * 10;
    ctx.translate((Math.random() - 0.5) * a * 2, (Math.random() - 0.5) * a * 1.2);
  }

  function drawDust() {
    const tint = dustTint();
    for (const d of feel.dust) {
      ctx.globalAlpha = Math.max(0, d.life / 0.32);
      ctx.fillStyle = tint;
      ctx.beginPath();
      const rr = d.r || 6;
      ctx.ellipse(wx(d.x), d.y, rr * 0.7, rr, 0, 0, Math.PI * 2);
      ctx.fill();
      ctx.globalAlpha = 1;
    }
  }

  function updateEnv(dt) {
    if (feel.particles.length < 12 && Math.random() < dt * 1.1) {
      const kind = scene === "school" ? "leaf" : scene === "frost" ? (frostSeg === 3 ? "glow" : "frost") : scene === "home" ? "paper" : "leaf";
      feel.particles.push({
        kind,
        x: camX + Math.random() * W,
        y: kind === "glow" ? (80 + Math.random() * 360) : (-20 + Math.random() * 80),
        vx: (Math.random() - 0.5) * (kind === "frost" ? 18 : 28),
        vy: kind === "glow" ? (Math.random() - 0.5) * 8 : 12 + Math.random() * 22,
        rot: Math.random() * Math.PI,
        spin: (Math.random() - 0.5) * 1.4,
        life: 3.5 + Math.random() * 4,
        s: 4 + Math.random() * 6,
      });
    }
    for (const p of feel.particles) {
      p.life -= dt;
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.rot += p.spin * dt;
    }
    feel.particles = feel.particles.filter((p) => p.life > 0 && p.y < H + 20);
  }

  function drawEnv() {
    for (const p of feel.particles) {
      ctx.save();
      ctx.globalAlpha = Math.min(0.55, p.life / 3);
      ctx.translate(wx(p.x), p.y);
      ctx.rotate(p.rot);
      if (p.kind === "glow") {
        ctx.fillStyle = "rgba(230,236,255,.7)";
        ctx.beginPath();
        ctx.arc(0, 0, p.s * 0.45, 0, Math.PI * 2);
        ctx.fill();
      } else if (p.kind === "frost") {
        ctx.fillStyle = "rgba(235,240,250,.75)";
        ctx.fillRect(-p.s * 0.3, -p.s * 0.3, p.s * 0.6, p.s * 0.6);
      } else if (p.kind === "paper") {
        ctx.fillStyle = "rgba(245,236,214,.7)";
        ctx.fillRect(-p.s * 0.5, -p.s * 0.3, p.s, p.s * 0.55);
      } else {
        ctx.fillStyle = "rgba(60,90,50,.55)";
        ctx.beginPath();
        ctx.ellipse(0, 0, p.s, p.s * 0.4, 0.4, 0, Math.PI * 2);
        ctx.fill();
      }
      ctx.restore();
    }
  }

  function drawParallaxNear() {
    ctx.save();
    ctx.translate(-camX * 0.12, 0);
    ctx.fillStyle = scene === "frost" ? "rgba(20,28,40,.16)" : scene === "home" ? "rgba(80,60,40,.1)" : "rgba(20,40,20,.12)";
    ctx.beginPath();
    ctx.moveTo(-40, H);
    for (let i = 0; i <= 16; i++) {
      const x = i * 160;
      ctx.quadraticCurveTo(x + 40, H - 28 - (i % 3) * 10, x + 120, H);
    }
    ctx.lineTo(W + camX + 200, H);
    ctx.closePath();
    ctx.fill();
    ctx.restore();
  }

  function scrapLedge() {
    if (scene === "frost" && frostSeg === 1) return { x: 1080, w: 88, h: 46 };
    if (scene === "frost" && frostSeg === 2) return { x: 1080, w: 88, h: 46 };
    if (scene === "frost" && frostSeg === 3) return { x: 720, w: 80, h: 42 };
    return null;
  }

  function sayCece(text, hold) {
    const box = $("say-box");
    if (!box || !text) return;
    $("say-name").textContent = "册册";
    $("say-text").textContent = text;
    box.classList.remove("hidden");
    sayTimer = hold || 2.2;
    speak(text);
  }

  function layoutCrumbs() {
    crumbs = [];
    if (scene === "school") {
      crumbs = [
        { x: 820, y: GROUND - 18, kind: "ink", got: false },
        { x: 1680, y: GROUND - 18, kind: "ink", got: false },
        { x: 2460, y: GROUND - 18, kind: "ink", got: false },
        { x: ROCK.x + 70, y: GROUND - ROCK.h - 16, kind: "scrap", got: false, line: null },
      ];
    } else if (scene === "frost") {
      const led = scrapLedge();
      if (frostSeg === 1) {
        crumbs = [
          { x: 250, y: GROUND - 18, kind: "ink", got: false },
          { x: 700, y: GROUND - 18, kind: "ink", got: false },
          { x: 1200, y: GROUND - 18, kind: "ink", got: false },
        ];
        if (led) crumbs.push({ x: led.x + led.w / 2, y: GROUND - led.h - 16, kind: "scrap", got: false, line: "这是『鹅』字的一点边角，它也想回家。" });
      } else if (frostSeg === 2) {
        crumbs = [
          { x: 250, y: GROUND - 18, kind: "ink", got: false },
          { x: 700, y: GROUND - 18, kind: "ink", got: false },
          { x: 1200, y: GROUND - 18, kind: "ink", got: false },
        ];
        if (led) crumbs.push({ x: led.x + led.w / 2, y: GROUND - led.h - 16, kind: "scrap", got: false, line: "风把这点字屑吹到路边了。" });
      } else {
        crumbs = [
          { x: 180, y: GROUND - 18, kind: "ink", got: false },
          { x: 640, y: GROUND - 18, kind: "ink", got: false },
        ];
        if (led) crumbs.push({ x: led.x + led.w / 2, y: GROUND - led.h - 16, kind: "scrap", got: false, line: "像一小片霜，又像没写完的字。" });
      }
    }
  }

  function updateCrumbs() {
    for (const c of crumbs) {
      if (c.absorb > 0) {
        c.absorb -= 0.016;
        c.x += (player.x - c.x) * 0.22;
        c.y += (player.y - 40 - c.y) * 0.22;
        if (c.absorb <= 0) c.absorb = 0;
        continue;
      }
      if (c.got) continue;
      if (Math.hypot(player.x - c.x, player.y - c.y) < 62) {
        c.got = true;
        c.absorb = 0.28;
        if (c.kind === "ink") {
          KFAudio.sfx("SX-18");
          spawnLandDust(c.x, 4, 0.5);
          if (ink < 3) { ink += 1; renderInk("fill"); }
        } else {
          KFAudio.sfx("SX-15");
          if (c.line) sayCece(c.line);
        }
      }
    }
  }

  function drawCrumbs() {
    const now = performance.now();
    for (const c of crumbs) {
      if (c.got && !(c.absorb > 0)) continue;
      const bob = c.absorb > 0 ? 0 : Math.sin(now / 400 + c.x) * 4;
      const x = wx(c.x), y = c.y + bob;
      const s = c.absorb > 0 ? Math.max(0.15, c.absorb / 0.28) : 1;
      ctx.save();
      ctx.translate(x, y);
      ctx.scale(s, s);
      ctx.globalAlpha = s;
      const im = c.kind === "ink" ? images.inkdrop : images.scrap;
      if (im) {
        const h = c.kind === "ink" ? 44 : 40;
        const w = h * (im.width / im.height);
        ctx.drawImage(im, -w / 2, -h + 6, w, h);
      } else if (c.kind === "ink") {
        ctx.shadowColor = "rgba(20,18,16,.7)";
        ctx.shadowBlur = 14 + Math.sin(now / 260) * 5;
        ctx.fillStyle = "#1a1a1a";
        ctx.beginPath();
        ctx.ellipse(0, 0, 7, 10, 0, 0, Math.PI * 2);
        ctx.fill();
        ctx.shadowBlur = 0;
        ctx.fillStyle = "rgba(255,255,255,.28)";
        ctx.beginPath();
        ctx.ellipse(-2, -3, 2.2, 3, 0, 0, Math.PI * 2);
        ctx.fill();
      } else {
        ctx.shadowColor = "rgba(210,160,70,.85)";
        ctx.shadowBlur = 16 + Math.sin(now / 280) * 5;
        ctx.fillStyle = "#f3ead2";
        ctx.strokeStyle = "#6a4a2a";
        ctx.lineWidth = 2;
        ctx.beginPath();
        ctx.rotate(-0.2);
        ctx.rect(-9, -11, 18, 16);
        ctx.fill();
        ctx.stroke();
        ctx.shadowBlur = 0;
        ctx.fillStyle = "#2c2116";
        ctx.font = "700 12px serif";
        ctx.textAlign = "center";
        ctx.fillText("字", 0, 2);
      }
      ctx.restore();
    }
  }

  function beginMeet(openFn) {
    if (meet) return;
    meet = { t: 0, dur: 0.72, openFn };
    freezeWalk();
    KFAudio.sfx("SX-16");
  }

  function updateMeet(dt) {
    if (!meet) return false;
    meet.t += dt;
    if (meet.t >= meet.dur) {
      const fn = meet.openFn;
      meet = null;
      if (fn) fn();
    }
    return true;
  }

  function softKnock() {
    const el = $("scene-quiz");
    if (!el) return;
    el.classList.remove("knock");
    void el.offsetWidth;
    el.classList.add("knock");
  }

  function celebrateQuiz(crit) {
    const el = $("scene-quiz");
    if (!el) return;
    el.classList.remove("warm", "warm-crit", "dian-zoom");
    void el.offsetWidth;
    el.classList.add(crit ? "warm-crit" : "warm", "dian-zoom");
    const layer = $("fx-layer");
    if (layer) {
      const ring = document.createElement("div");
      ring.className = "fx-cheer";
      layer.appendChild(ring);
      setTimeout(() => ring.remove(), 700);
    }
  }

  function resetXmAnim() {
    player.anim = "idle";
    player.animF = 0;
    player.animT = 0;
    player.skill = null;
  }

  // 技能槽：player.skill 有值时由技能状态接管，不抢切走跑跳。技能帧未到，暂不启用。
  function updateXmAnim(dt) {
    if (player.skill) return;
    const moving = Math.abs(player.vx) > 40;
    const was = player.anim;

    if (!player.onGround) {
      if (was !== "jump_start" && was !== "jump_air") {
        player.anim = "jump_start";
        player.animF = 0;
        player.animT = 0;
      }
      if (player.anim === "jump_start") {
        player.animT += dt;
        const sp = 1 / 16;
        while (player.animT >= sp) {
          player.animT -= sp;
          if (player.animF < 1) player.animF += 1;
          else {
            player.anim = "jump_air";
            player.animF = 2;
            player.animT = 0;
            break;
          }
        }
        if (player.anim === "jump_start" && player.vy > -200) {
          player.anim = "jump_air";
          player.animF = player.vy < 180 ? 3 : 4;
          player.animT = 0;
        }
      }
      if (player.anim === "jump_air") {
        if (player.vy < -280) player.animF = 2;
        else if (player.vy < 180) player.animF = 3;
        else player.animF = 4;
      }
      return;
    }

    if (was === "jump_air" || was === "jump_start") {
      player.anim = "jump_land";
      player.animF = 5;
      player.animT = 0;
    }
    if (player.anim === "jump_land") {
      player.animT += dt;
      if (player.animF === 5 && player.animT >= 1 / 10) {
        player.animF = 6;
        player.animT = 0;
      } else if (player.animF === 6 && player.animT >= 1 / 11) {
        player.anim = moving ? "run" : "idle";
        player.animF = 0;
        player.animT = 0;
      }
      return;
    }
    if (moving) {
      if (player.anim !== "run") {
        player.anim = "run";
        player.animF = 0;
        player.animT = 0;
      }
      player.animT += dt;
      const sp = 1 / 7;
      while (player.animT >= sp) {
        player.animT -= sp;
        player.animF = (player.animF + 1) % 8;
        if (player.onGround && (player.animF === 0 || player.animF === 4)) {
          const step = scene === "frost" ? "SX-step-frost" : scene === "home" ? "SX-step-wood" : "SX-step-dirt";
          KFAudio.sfx(step);
        }
      }
    } else {
      if (player.anim !== "idle") {
        player.anim = "idle";
        player.animF = 0;
        player.animT = 0;
      }
      player.animT += dt;
      const sp = 1 / 8;
      while (player.animT >= sp) {
        player.animT -= sp;
        player.animF = (player.animF + 1) % 6;
      }
    }
  }

  function walkAxis(dt) {
    if (sayTimer > 0 && sayTimer < 1e8) {
      sayTimer -= dt;
      if (sayTimer <= 0) hideSay();
    }
    if (cmdPhase !== "off") {
      updateXmAnim(dt);
      return;
    }
    const axis = joy.active ? joy.x : (keys.right ? 1 : 0) - (keys.left ? 1 : 0);
    const moving = Math.abs(axis) > 0.22;
    if (moving || keys.jump) lastMoveAt = 0;
    else lastMoveAt += dt;
    if (keys.jump) player.jumpBuf = 0.1;
    else player.jumpBuf = Math.max(0, (player.jumpBuf || 0) - dt);
    const spd = feel.landLag > 0 ? 120 : 220;
    const target = moving ? axis * spd : 0;
    let vx = player.vx || 0;
    const reversing = player.onGround && moving && Math.abs(vx) > 50 && Math.sign(vx) !== Math.sign(target);
    if (reversing) {
      vx += -Math.sign(vx) * 2800 * dt;
      if (Math.sign(vx) === Math.sign(target) || Math.abs(vx) < 30) vx = 0;
      feel.skid = 0.14;
      if (Math.random() < dt * 18) spawnLandDust(player.x, 2, 0.45);
    } else {
      const acc = player.onGround ? 2600 : 1500;
      if (moving) {
        vx += Math.sign(target - vx) * acc * dt;
        if ((target - vx) * Math.sign(target || 1) <= 0) vx = target;
      } else if (player.onGround) {
        vx *= Math.exp(-10 * dt);
        if (Math.abs(vx) < 12) vx = 0;
      }
    }
    stepActor(player, dt, vx);
    if ((keys.jump || player.jumpBuf > 0) && (player.onGround || player.coyote > 0)) {
      jumpActor(player, -920);
      player.jumpBuf = 0;
    }
    if (!keys.jump && !player.jumpCut && !player.onGround && player.vy < -200) {
      player.vy = Math.max(player.vy * 0.55, -560);
      player.jumpCut = true;
    }
    if (player.bump > 0) player.bump -= dt;
    if (!moving && !keys.jump) {
      feel.fidget += dt;
      if (lastMoveAt > 3.2 && feel.fidget > 5) {
        feel.fidget = 0;
        feel.squash = 0.94;
        feel.stretch = 1.06;
      }
      if (lastMoveAt > 2.6 && feel.ceceFlip <= 0 && Math.random() < dt * 0.22) feel.ceceFlip = 0.48;
    } else {
      feel.fidget = 0;
    }
    cece.bob += dt * 2.2;
    cece.x += (player.x - 120 - cece.x) * Math.min(1, dt * 3);
    cece.y = GROUND - 240 + Math.sin(cece.bob) * 16;
    const lookT = (player.facing || 1) * 90 + vx * 0.12;
    feel.look += (lookT - feel.look) * Math.min(1, dt * 2.2);
    camX = Math.max(0, Math.min(Math.max(0, worldW - W), player.x - 420 + feel.look));
    updateXmAnim(dt);
    updateCrumbs();
  }

  function updateSchool(dt) {
    if (updateMeet(dt)) {
      updateXmAnim(dt);
      return;
    }
    walkAxis(dt);
    updateTeacher(dt);

    if (!wallDone && player.x > WALL_X - 40 && teacher.phase === "atWall") {
      openSchoolQuiz("wall");
      return;
    }
    if (wallDone && !battleDone && player.x > BATTLE_X - 40 && (teacher.phase === "atBattle" || teacher.phase === "toBattle")) {
      teacher.phase = "atBattle";
      monster.visible = true;
      beginMeet(() => openSchoolQuiz("battle"));
      return;
    }
    if (battleDone && !gateDone && player.x > GATE_X - 80 && teacher.phase === "atGate") {
      gateDone = true;
      showSay("DH-XT-10", { waitClick: true, onEnd: startMapIntro });
    }

    if (scene === "school" && teacher.phase !== "intro" && lastMoveAt > 5 && performance.now() - said03at > 8000) {
      said03at = performance.now();
      showSay("DH-XT-03", { hold: 2.4 });
    }

    if (gateDone && mapIntroSeen && player.x > GATE_X - 160) showHomeAct("回地图", "map");
    else if (scene === "school") hideHomeAct();
  }

  function updateFrost(dt) {
    if (updateMeet(dt)) {
      updateXmAnim(dt);
      return;
    }
    walkAxis(dt);
    for (const mob of frostMobs) {
      if (mob.done || mob.locked) continue;
      if (player.x > mob.x - 50) {
        let key;
        if (mob.key === "elite") key = "精1-1";
        else if (mob.key === "elite2") key = "精2-1";
        else if (mob.key === "fox") key = age === "10" ? "狐10" : "狐1";
        else if (mob.key === "tutu") key = tutuKey || "涂1";
        else key = mob.key;
        beginMeet(() => openFrostQuiz(key));
        return;
      }
    }
  }

  function updateQuiz(dt) {
    if (cmdPhase !== "quiz" || !examTicking || quizLocked) return;
    examLeft -= dt;
    renderTimer();
    if (examLeft <= 0) {
      examLeft = 0;
      examTicking = false;
      onExamFail();
    }
  }

  function teacherJumpIfNeeded() {
    const overStream = teacher.x > STREAM_L - 90 && teacher.x < STREAM_R && teacher.onGround;
    const beforeRock = teacher.x > ROCK.x - 90 && teacher.x < ROCK.x + 20 && teacher.onGround && teacher.y >= GROUND - 2;
    if (overStream) jumpActor(teacher, -980);
    else if (beforeRock) jumpActor(teacher, -820);
  }

  function updateTeacher(dt) {
    let ax = 0;
    const dist = teacher.x - player.x;
    if (teacher.phase === "intro") {
      ax = 0;
    } else if (teacher.phase === "lead" || teacher.phase === "toBattle" || teacher.phase === "toGate") {
      if (dist > 420) ax = 0;
      else ax = 240;
      if (!said02 && teacher.x > STREAM_L - 260) {
        said02 = true;
        showSay("DH-XT-02", { hold: 3.0 });
      }
      const target = teacher.phase === "lead" ? WALL_X - 160
        : teacher.phase === "toBattle" ? BATTLE_X - 140
        : GATE_X - 40;
      if (teacher.x >= target) {
        teacher.x = target;
        ax = 0;
        if (teacher.phase === "lead") teacher.phase = "atWall";
        else if (teacher.phase === "toBattle") teacher.phase = "atBattle";
        else if (teacher.phase === "toGate") teacher.phase = "atGate";
      }
      teacherJumpIfNeeded();
    } else {
      ax = 0;
    }
    stepActor(teacher, dt, ax);
  }

  /* ---------- draw ---------- */
  function drawImg(img, x, y, h, flip) {
    if (!img) return;
    const w = img.width * (h / img.height);
    ctx.save();
    ctx.translate(x, y);
    if (flip) { ctx.scale(-1, 1); ctx.drawImage(img, -w / 2, -h, w, h); }
    else ctx.drawImage(img, -w / 2, -h, w, h);
    ctx.restore();
  }

  function xmFrame() {
    const a = player.anim;
    let set = "idle", idx = player.animF || 0;
    if (a === "run") { set = "run"; idx = idx % 8; }
    else if (a === "jump_start") { set = "jump"; idx = Math.min(idx, 1); }
    else if (a === "jump_air" || a === "jump_land") { set = "jump"; }
    else { set = "idle"; idx = idx % 6; }
    const bank = images.xm && images.xm[set];
    return (bank && bank[idx]) || images.xiaomo_idle;
  }

  function drawXm(x, y, flip) {
    const img = xmFrame();
    if (!img) return;
    const scale = XM.DRAW_H / XM.CAN_H;
    const dw = XM.CAN_W * scale;
    const dh = XM.CAN_H * scale;
    const fx = XM.ORIGIN_X * scale;
    const fy = XM.ORIGIN_Y * scale;
    ctx.save();
    ctx.translate(x, y);
    if (flip) ctx.scale(-1, 1);
    ctx.scale(feel.stretch, feel.squash);
    ctx.drawImage(img, -fx, -fy, dw, dh);
    ctx.restore();
  }

  function drawSky() {
    const g = ctx.createLinearGradient(0, 0, 0, H);
    g.addColorStop(0, "#f6ebd2");
    g.addColorStop(0.55, "#e7d7b0");
    g.addColorStop(1, "#cbb889");
    ctx.fillStyle = g;
    ctx.fillRect(0, 0, W, H);
  }

  function drawMountains() {
    const p = camX * 0.25;
    ctx.fillStyle = "rgba(120,140,110,.45)";
    ctx.beginPath();
    ctx.moveTo(-200 - p, 420);
    for (let i = 0; i < 12; i++) {
      const x = -200 - p + i * 260;
      ctx.quadraticCurveTo(x + 80, 260 - (i % 3) * 40, x + 200, 420);
    }
    ctx.lineTo(W + 200, 720);
    ctx.lineTo(-200, 720);
    ctx.fill();
    ctx.fillStyle = "rgba(90,110,85,.35)";
    const p2 = camX * 0.4;
    ctx.beginPath();
    ctx.moveTo(-100 - p2, 480);
    for (let i = 0; i < 14; i++) {
      const x = -100 - p2 + i * 220;
      ctx.quadraticCurveTo(x + 70, 340 - (i % 2) * 30, x + 180, 500);
    }
    ctx.fill();
  }

  function bamboo(x, baseY, h, shade) {
    ctx.strokeStyle = shade;
    ctx.lineWidth = 7;
    ctx.beginPath();
    ctx.moveTo(x, baseY);
    ctx.quadraticCurveTo(x + 8, baseY - h * 0.5, x - 4, baseY - h);
    ctx.stroke();
    ctx.lineWidth = 3;
    for (let i = 0; i < 4; i++) {
      const y = baseY - h * (0.3 + i * 0.16);
      ctx.beginPath();
      ctx.moveTo(x, y);
      ctx.quadraticCurveTo(x + 28, y - 10, x + 50, y + 8);
      ctx.stroke();
      ctx.beginPath();
      ctx.moveTo(x, y + 8);
      ctx.quadraticCurveTo(x - 24, y - 8, x - 46, y + 12);
      ctx.stroke();
    }
  }

  function wx(x) { return x - camX; }

  function drawGround() {
    ctx.fillStyle = "#d7c297";
    ctx.fillRect(0, GROUND, W, H - GROUND);
    ctx.fillStyle = "#c9b183";
    ctx.fillRect(0, GROUND, W, 8);
    const sl = wx(STREAM_L), sr = wx(STREAM_R);
    if (sr > 0 && sl < W) {
      const grd = ctx.createLinearGradient(0, GROUND, 0, H);
      grd.addColorStop(0, "#8fb8b8");
      grd.addColorStop(1, "#5e8a8f");
      ctx.fillStyle = grd;
      ctx.beginPath();
      ctx.moveTo(sl, GROUND);
      ctx.bezierCurveTo(sl + 20, GROUND + 8, sl + 40, GROUND + 4, sl + 60, GROUND + 10);
      ctx.lineTo(sr, GROUND);
      ctx.lineTo(sr, H);
      ctx.lineTo(sl, H);
      ctx.closePath();
      ctx.fill();
      ctx.strokeStyle = "rgba(255,255,255,.28)";
      ctx.lineWidth = 2;
      ctx.beginPath();
      ctx.moveTo(sl + 16, GROUND + 18);
      ctx.quadraticCurveTo((sl+sr)/2, GROUND + 28, sr - 16, GROUND + 16);
      ctx.stroke();
      ctx.fillStyle = "#b89a6a";
      ctx.fillRect(sl - 16, GROUND - 10, 18, 16);
      ctx.fillRect(sr - 2, GROUND - 10, 18, 16);
    }
    const rx = wx(ROCK.x), ry = GROUND - ROCK.h;
    if (rx + ROCK.w > 0 && rx < W) {
      ctx.fillStyle = "#8a8678";
      ctx.beginPath();
      ctx.moveTo(rx, GROUND);
      ctx.quadraticCurveTo(rx + 20, ry - 6, rx + ROCK.w * 0.5, ry);
      ctx.quadraticCurveTo(rx + ROCK.w - 16, ry + 8, rx + ROCK.w, GROUND);
      ctx.fill();
      ctx.fillStyle = "rgba(255,255,255,.15)";
      ctx.beginPath();
      ctx.ellipse(rx + 40, ry + 28, 16, 10, 0, 0, Math.PI * 2);
      ctx.fill();
    }
  }

  function drawBuilding(x, kind) {
    const sx = wx(x);
    if (sx < -260 || sx > W + 260) return;
    if (kind === "hall") {
      ctx.fillStyle = "#6d4c32";
      ctx.fillRect(sx - 140, GROUND - 160, 280, 160);
      ctx.fillStyle = "#8b3a2a";
      ctx.beginPath();
      ctx.moveTo(sx - 170, GROUND - 150);
      ctx.lineTo(sx, GROUND - 230);
      ctx.lineTo(sx + 170, GROUND - 150);
      ctx.closePath();
      ctx.fill();
      ctx.fillStyle = "#f0e2b8";
      ctx.fillRect(sx - 30, GROUND - 90, 36, 90);
    } else if (kind === "wall") {
      ctx.fillStyle = "#cbb99a";
      ctx.fillRect(sx - 90, GROUND - 200, 200, 200);
      ctx.strokeStyle = "#8a5a32";
      ctx.lineWidth = 4;
      ctx.strokeRect(sx - 90, GROUND - 200, 200, 200);
      ctx.fillStyle = "#2c2116";
      ctx.font = "700 22px serif";
      ctx.textAlign = "center";
      const lines = ["床前明月光", "疑是地上——"];
      lines.forEach((t, i) => ctx.fillText(t, sx + 10, GROUND - 140 + i * 36));
      if (wallDone) ctx.fillText("霜", sx + 10, GROUND - 68);
    } else if (kind === "gate") {
      ctx.fillStyle = "#5a3a22";
      ctx.fillRect(sx - 16, GROUND - 240, 24, 240);
      ctx.fillRect(sx + 110, GROUND - 240, 24, 240);
      ctx.fillStyle = "#8b3a2a";
      ctx.fillRect(sx - 40, GROUND - 270, 190, 40);
      ctx.fillStyle = "#f0e2b8";
      ctx.font = "700 22px serif";
      ctx.textAlign = "center";
      ctx.fillText("山门", sx + 66, GROUND - 243);
    }
  }

  function drawActors() {
    ctx.save();
    if (player.bump > 0) ctx.translate(Math.sin(player.bump * 40) * 8, 0);
    drawXm(wx(player.x), player.y, player.facing < 0);
    ctx.restore();
    ctx.save();
    if (feel.ceceFlip > 0) {
      const p = Math.sin((1 - feel.ceceFlip / 0.48) * Math.PI);
      ctx.translate(wx(cece.x), cece.y + 90);
      ctx.rotate(-0.12 * p);
      ctx.scale(1 - 0.08 * p, 1);
      drawImg(images.cece_front, 0, 0, 110, false);
    } else {
      drawImg(images.cece_front, wx(cece.x), cece.y + 90, 110, false);
    }
    ctx.restore();
  }

  function drawSchool() {
    drawSky();
    drawMountains();
    for (let i = 0; i < 18; i++) {
      const x = wx(80 + i * 260) + (i % 2) * 30;
      bamboo(x, GROUND, 220 + (i % 3) * 40, i % 2 ? "rgba(50,80,45,.45)" : "rgba(40,70,40,.55)");
    }
    drawBuilding(360, "hall");
    drawGround();
    drawBuilding(WALL_X + 40, "wall");
    drawBuilding(GATE_X, "gate");

    if (monster.visible && !monster.gone) {
      if (meet) {
        const s = 1 + 0.06 * Math.sin(meet.t * 10);
        ctx.save();
        ctx.translate(wx(monster.x), monster.y);
        ctx.scale(s, s);
        drawImg(images.canzizai_front, 0, 0, 200, false);
        ctx.restore();
      } else {
        drawImg(images.canzizai_front, wx(monster.x), monster.y, 200, false);
      }
    }

    const tStill = teacher.onGround && Math.abs(teacher.vx) < 20;
    const tImg = tStill ? images.moxiansheng_front : images.moxiansheng_side;
    const tFlip = tStill ? false : teacher.facing > 0;
    drawImg(tImg, wx(teacher.x), teacher.y, 230, tFlip);
    drawActors();
    for (let i = 0; i < 10; i++) {
      const x = wx(200 + i * 420) - camX * 0.12;
      bamboo(x + 80, GROUND + 8, 160, "rgba(30,60,30,.28)");
    }
    drawCrumbs();
    drawEnv();
    drawParallaxNear();
  }

  function inkTree(x, h, shade) {
    ctx.strokeStyle = shade;
    ctx.lineWidth = 8;
    ctx.beginPath();
    ctx.moveTo(x, GROUND);
    ctx.quadraticCurveTo(x + 10, GROUND - h * 0.45, x - 8, GROUND - h);
    ctx.stroke();
    ctx.lineWidth = 3;
    ctx.beginPath();
    ctx.moveTo(x - 6, GROUND - h * 0.72);
    ctx.quadraticCurveTo(x - 50, GROUND - h * 0.85, x - 70, GROUND - h * 0.6);
    ctx.moveTo(x - 2, GROUND - h * 0.8);
    ctx.quadraticCurveTo(x + 40, GROUND - h * 1.05, x + 64, GROUND - h * 0.7);
    ctx.stroke();
  }

  function drawWide(bg, fill) {
    if (bg) {
      const bw = bg.width, bh = bg.height;
      ctx.drawImage(bg, -camX, 0, bw, bh);
      if (-camX + bw < W) {
        ctx.fillStyle = fill;
        ctx.fillRect(-camX + bw, 0, W - (-camX + bw) + 2, H);
      }
      if (camX < 0) {
        ctx.fillStyle = fill;
        ctx.fillRect(0, 0, -camX, H);
      }
    } else {
      ctx.fillStyle = fill;
      ctx.fillRect(0, 0, W, H);
    }
  }

  function drawLedge(r) {
    if (!r) return;
    const x = wx(r.x), y = GROUND, w = r.w, h = r.h;
    ctx.fillStyle = scene === "frost" && frostSeg === 3 ? "rgba(30,38,55,.55)" : "rgba(70,78,92,.4)";
    ctx.beginPath();
    ctx.moveTo(x, y);
    ctx.quadraticCurveTo(x + w * 0.3, y - h - 6, x + w * 0.55, y - h);
    ctx.quadraticCurveTo(x + w * 0.8, y - h + 4, x + w, y);
    ctx.closePath();
    ctx.fill();
  }

  function drawFrost() {
    const bg = frostSeg === 3 ? images.frost3_path : frostSeg === 2 ? images.frost2_path : images.frost_path;
    drawWide(bg, "#2a3348");
    drawLedge(scrapLedge());
    for (const mob of frostMobs) {
      if (mob.done) continue;
      let kind = "front", h = 200;
      if (mob.key === "fox") { kind = "fox"; h = 260; }
      else if (mob.key === "tutu") { kind = "tutu"; h = 300; }
      else if (mob.key === "elite" || mob.key === "elite2") { kind = "elite"; h = 250; }
      const img = typoImg(kind, mob.typo);
      ctx.save();
      if (meet) {
        const s = 1 + 0.06 * Math.sin(meet.t * 10);
        const mx = wx(mob.x + 40);
        ctx.translate(mx, GROUND);
        ctx.scale(s, s);
        drawImg(img, 0, 0, h, false);
      } else {
        drawImg(img, wx(mob.x + 40), GROUND, h, false);
      }
      ctx.restore();
    }
    drawActors();
    drawCrumbs();
    drawEnv();
    drawParallaxNear();
  }

  function drawHome() {
    let bg;
    if (homeKind === "dui") bg = images.home_dui;
    else bg = (homeLit.shi && images.home_shi_lit) ? images.home_shi_lit : images.home_shi;
    drawWide(bg, homeKind === "dui" ? "#7a6a50" : "#c8b894");
    drawActors();
    drawEnv();
    drawParallaxNear();
  }

  function drawTag() {
    drawWide(images.tag_path, "#5a6a58");
    drawActors();
    drawEnv();
    drawParallaxNear();
  }

  function loop(ts) {
    const dt = Math.min(0.033, (ts - lastT) / 1000 || 0.016);
    lastT = ts;
    updateFeel(dt);
    const frozen = feel.pause > 0;
    if (scene === "school") {
      if (!frozen) updateSchool(dt);
      if (scene === "school") { ctx.save(); applyFeelCam(); drawSchool(); drawDust(); ctx.restore(); }
    } else if (scene === "frost") {
      if (!frozen) updateFrost(dt);
      if (scene === "frost") { ctx.save(); applyFeelCam(); drawFrost(); drawDust(); ctx.restore(); }
    } else if (scene === "home") {
      if (!frozen) updateHome(dt);
      if (scene === "home") { ctx.save(); applyFeelCam(); drawHome(); drawDust(); ctx.restore(); }
    } else if (scene === "tag") {
      if (!frozen) updateTag(dt);
      if (scene === "tag") { ctx.save(); applyFeelCam(); drawTag(); drawDust(); ctx.restore(); }
    } else if (scene === "quiz") {
      if (!frozen) updateQuiz(dt);
    } else if (scene === "scroll" && !scrollPaused) {
      scrollT += dt * 1000;
      if (scrollT >= scrollList[scrollIndex].dur) nextScroll();
    }
    requestAnimationFrame(loop);
  }

  async function main() {
    bindInput();
    try {
      await loadAll();
    } catch (err) {
      $("loading").querySelector(".loading-sub").textContent = "资源没铺开，请用本地服务打开。";
      console.error(err);
      return;
    }
    if (/[?&]qa=1\b/.test(location.search)) {
      window.__qa = {
        startSchool, openSchoolQuiz, openFrostQuiz, startFrost, endFrost,
        startMap, startMapIntro, startHome, visitSchool, startTagPath, flyHome, finishTutu,
        offerFrostDoor, player, teacher, frostMobs, frostDone, homeLit, homeSeen, shelfPoems,
        getFrostMobs(){ return frostMobs; }, getFrostSeg(){ return frostSeg; }, getTutuKey(){ return tutuKey; },
        getBattle(){ return { qi, ink, brushPow, inkGuard, skillUnlock, chaos, chaosMax, cmdPhase, washReady }; },
        getCrumbs(){ return crumbs.map(c => ({ x:c.x, y:c.y, kind:c.kind, got:c.got, line:c.line||null, absorb:c.absorb||0 })); },
        getFb(){
          const q=$("qi-walk"), iw=$("ink-walk"), bar=$("cmd-bar"), bz=$("btn-cmd-buzi"), mx=$("btn-cmd-moxi"), bub=$("bubble"), sk=$("skill-get");
          return {
            taughtCmd, pendingMoxi, flashSkill,
            hud:{ qi:!q.classList.contains("hidden"), ink: iw && !iw.classList.contains("hidden") },
            cmd:{ hidden: bar.classList.contains("hidden"), buziLocked: bz.classList.contains("locked"), moxiLocked: mx.classList.contains("locked"), buziHidden: bz.classList.contains("hidden"), moxiHidden: mx.classList.contains("hidden") },
            bubble: bub && !bub.classList.contains("hidden") ? bub.textContent : "",
            unlock: sk && !sk.classList.contains("hidden") ? $("skill-get-text").textContent : "",
            qi, ink, cmdPhase, joy:{x:joy.x, active:joy.active},
            scene, frostSeg
          };
        },
        pickJoy(dx){
          const base=$("joy-base"), r=base.getBoundingClientRect();
          const ev=(type,x,y,id)=>{
            base.dispatchEvent(new PointerEvent(type,{pointerId:id,pointerType:"mouse",clientX:x,clientY:y,bubbles:true,cancelable:true,buttons:type==="pointerup"?0:1}));
          };
          ev("pointerdown", r.left+r.width/2, r.top+r.height/2, 7);
          ev("pointermove", r.left+r.width/2+dx, r.top+r.height/2, 7);
          return {x:joy.x, active:joy.active};
        },
        endPickJoy(){
          window.dispatchEvent(new PointerEvent("pointerup",{pointerId:7,pointerType:"mouse",bubbles:true}));
        },
        getFeel(){ return { look: feel.look, skid: feel.skid, landLag: feel.landLag, pause: feel.pause }; },
        getMeet(){ return meet ? { t: meet.t, dur: meet.dur } : null; },
        setInk(n){ ink = n; renderInk(); },
        setSkills(b, m){ skillUnlock.buzi = !!b; skillUnlock.moxi = !!m; syncCmdButtons(); },
        cmdBrush(){ onCmdBrush(); }, cmdSkill(id){ onCmdSkill(id); }, cmdDian(){ beginDianhua(); },
        setAge(a){ age = a; },
        setRight(v){ keys.right = !!v; if(!v) keys.left = false; },
        setLeft(v){ keys.left = !!v; if(!v) keys.right = false; },
        jump(){ keys.jump = true; setTimeout(() => keys.jump = false, 180); },
        holdJump(on){ keys.jump = !!on; },
        anim(){ return { anim: player.anim, f: player.animF, x: player.x, y: player.y, vy: player.vy, face: player.facing }; },
      };
    }
    gotoAge();
    requestAnimationFrame(loop);
  }

  main();
})();
