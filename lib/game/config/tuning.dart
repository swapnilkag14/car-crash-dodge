import 'dart:ui';

/// Every gameplay number lives here. Components read from these classes and
/// never hard-code values.

/// Physics constants for one kind of car. Player and enemies share
/// [CarPhysics] but get different [CarTuning] presets.
class CarTuning {
  const CarTuning({
    required this.maxSpeed,
    required this.acceleration,
    required this.turnSpeed,
    required this.normalGrip,
    required this.driftGrip,
    required this.drag,
    required this.minSteerFactor,
    required this.steerDeadzone,
    required this.hardTurnSideSpeed,
    required this.hardTurnForwardRatio,
    required this.slipFullSideSpeed,
  });

  /// World units (logical px) per second.
  final double maxSpeed;

  /// Units per second² at full throttle.
  final double acceleration;

  /// Radians per second at full speed.
  final double turnSpeed;

  /// Lateral velocity kept per 60 fps frame while gripping. Lower = more grip.
  final double normalGrip;

  /// Lateral velocity kept per 60 fps frame while drifting. Closer to 1 = more slide.
  final double driftGrip;

  /// Overall velocity kept per 60 fps frame.
  final double drag;

  /// Steering strength multiplier at (near) zero speed, 0..1.
  final double minSteerFactor;

  /// Input length below which the car does not steer.
  final double steerDeadzone;

  /// Sideways speed above which a fast turn becomes an automatic drift.
  final double hardTurnSideSpeed;

  /// Forward speed (as a fraction of [maxSpeed]) needed for an automatic drift.
  final double hardTurnForwardRatio;

  /// Sideways speed that maps to slipAmount = 1.
  final double slipFullSideSpeed;
}

enum EnemyType { chaser, police, truck, rammer, bomb }

/// A garage car: cosmetic look (sprites `car_<id>_<damage>`) plus small stat
/// differences.
class CarSpec {
  const CarSpec({
    required this.id,
    required this.name,
    required this.price,
    required this.car,
    required this.blurb,
  });

  final String id;
  final String name;
  final int price;
  final CarTuning car;
  final String blurb;
}

enum ArenaId { desert, city, snow }

/// An arena: ground texture (`ground_<id>_<scale>x.png`), surface grip and
/// obstacle mix.
class ArenaSpec {
  const ArenaSpec({
    required this.id,
    required this.name,
    required this.gripScale,
    required this.rockWeight,
    required this.barrelWeight,
    required this.coneWeight,
    required this.oilWeight,
    required this.groundColor,
    required this.skidColor,
    required this.smokeColor,
  });

  final ArenaId id;
  final String name;

  /// Scales how much sideways slip grip removes. 1 = normal, < 1 = slippery
  /// (snow), > 1 = grippier.
  final double gripScale;

  final double rockWeight;
  final double barrelWeight;
  final double coneWeight;
  final double oilWeight;

  /// Clear colour behind the ground texture.
  final Color groundColor;
  final Color skidColor;
  final Color smokeColor;
}

class EnemyTypeTuning {
  const EnemyTypeTuning({
    required this.car,
    required this.length,
    required this.width,
    required this.unlockTime,
    required this.weight,
    required this.maxAlive,
  });

  final CarTuning car;
  final double length;
  final double width;
  final double unlockTime;
  final double weight;
  final int maxAlive;
}

class Tuning {
  Tuning._();

  // ---------------------------------------------------------------- Cars
  static const player = CarTuning(
    maxSpeed: 420,
    acceleration: 600,
    turnSpeed: 3.2,
    normalGrip: 0.90,
    driftGrip: 0.985,
    drag: 0.985,
    minSteerFactor: 0.3,
    steerDeadzone: 0.1,
    hardTurnSideSpeed: 120,
    hardTurnForwardRatio: 0.6,
    slipFullSideSpeed: 200,
  );

  // ---------------------------------------------------------------- Garage
  static const drifterCar = CarTuning(
    maxSpeed: 410,
    acceleration: 590,
    turnSpeed: 3.5,
    normalGrip: 0.93,
    driftGrip: 0.99,
    drag: 0.985,
    minSteerFactor: 0.3,
    steerDeadzone: 0.1,
    hardTurnSideSpeed: 110,
    hardTurnForwardRatio: 0.55,
    slipFullSideSpeed: 200,
  );

  static const boltCar = CarTuning(
    maxSpeed: 465,
    acceleration: 680,
    turnSpeed: 2.95,
    normalGrip: 0.90,
    driftGrip: 0.985,
    drag: 0.985,
    minSteerFactor: 0.3,
    steerDeadzone: 0.1,
    hardTurnSideSpeed: 125,
    hardTurnForwardRatio: 0.6,
    slipFullSideSpeed: 200,
  );

  static const brickCar = CarTuning(
    maxSpeed: 395,
    acceleration: 560,
    turnSpeed: 3.4,
    normalGrip: 0.86,
    driftGrip: 0.98,
    drag: 0.985,
    minSteerFactor: 0.35,
    steerDeadzone: 0.1,
    hardTurnSideSpeed: 135,
    hardTurnForwardRatio: 0.62,
    slipFullSideSpeed: 210,
  );

  /// Garage order = display order. The first car is free and owned at start.
  static const garage = [
    CarSpec(
      id: 'pebble',
      name: 'Pebble',
      price: 0,
      car: player,
      blurb: 'Balanced little hatch.',
    ),
    CarSpec(
      id: 'drifter',
      name: 'Drifter',
      price: 300,
      car: drifterCar,
      blurb: 'Loose rear, sharp steering.',
    ),
    CarSpec(
      id: 'bolt',
      name: 'Bolt',
      price: 600,
      car: boltCar,
      blurb: 'Fastest, but wide turns.',
    ),
    CarSpec(
      id: 'brick',
      name: 'Brick',
      price: 900,
      car: brickCar,
      blurb: 'Grippy and nimble, lower top speed.',
    ),
  ];

  /// Stat bars in the garage: value ranges mapped to 0..1.
  static const double statSpeedMin = 360, statSpeedMax = 480;
  static const double statAccelMin = 520, statAccelMax = 700;
  static const double statTurnMin = 2.7, statTurnMax = 3.6;

  // ---------------------------------------------------------------- Arenas
  static const arenas = [
    ArenaSpec(
      id: ArenaId.desert,
      name: 'Desert',
      gripScale: 1.0,
      rockWeight: 4,
      barrelWeight: 1.5,
      coneWeight: 1.5,
      oilWeight: 1,
      groundColor: Color(0xFFEBC98F),
      skidColor: Color(0xFF8A6A3D),
      smokeColor: Color(0xFFF3DDB3),
    ),
    ArenaSpec(
      id: ArenaId.city,
      name: 'City',
      gripScale: 1.1,
      rockWeight: 1,
      barrelWeight: 3,
      coneWeight: 4,
      oilWeight: 2,
      groundColor: Color(0xFF4A4E69),
      skidColor: Color(0xFF1C1D29),
      smokeColor: Color(0xFFD9DBE6),
    ),
    ArenaSpec(
      id: ArenaId.snow,
      name: 'Snow',
      gripScale: 0.55,
      rockWeight: 3,
      barrelWeight: 2,
      coneWeight: 2,
      oilWeight: 0.5,
      groundColor: Color(0xFFEEF4FA),
      skidColor: Color(0xFF9AAABD),
      smokeColor: Color(0xFFFFFFFF),
    ),
  ];

  static ArenaSpec arena(ArenaId id) => arenas.firstWhere((a) => a.id == id);
  static CarSpec carById(String id) =>
      garage.firstWhere((c) => c.id == id, orElse: () => garage.first);

  // ---------------------------------------------------------------- Art
  /// Transparent border around every sprite (room for drop shadows), in
  /// logical units. Sprites are drawn this much larger than the hitbox.
  static const double spriteMargin = 4;

  /// Side of one ground texture tile, in logical units.
  static const double groundTileSize = 256;

  /// Devices above this pixel ratio load the 3x art, others the 2x art.
  static const double art3xThreshold = 2.25;

  /// Drop shadow under sprites, in screen-fixed logical units (light from
  /// the top-left, so shadows fall down-right).
  static const double shadowOffsetX = 2.0;
  static const double shadowOffsetY = 3.0;

  /// Smoke puffs per second from the bonnet at 1 HP.
  static const double damageSmokeRate = 6;

  /// Basic chaser: same model as the player but turns worse and slides more,
  /// so it overshoots sharp turns.
  static const enemy = CarTuning(
    maxSpeed: 400,
    acceleration: 520,
    turnSpeed: 2.1,
    normalGrip: 0.94,
    driftGrip: 0.99,
    drag: 0.985,
    minSteerFactor: 0.4,
    steerDeadzone: 0.1,
    hardTurnSideSpeed: 110,
    hardTurnForwardRatio: 0.55,
    slipFullSideSpeed: 200,
  );

  static const police = CarTuning(
    maxSpeed: 480,
    acceleration: 640,
    turnSpeed: 2.5,
    normalGrip: 0.93,
    driftGrip: 0.99,
    drag: 0.985,
    minSteerFactor: 0.4,
    steerDeadzone: 0.1,
    hardTurnSideSpeed: 110,
    hardTurnForwardRatio: 0.55,
    slipFullSideSpeed: 200,
  );

  /// Slow and grippy; it ploughs through other enemies.
  static const truck = CarTuning(
    maxSpeed: 250,
    acceleration: 300,
    turnSpeed: 1.5,
    normalGrip: 0.85,
    driftGrip: 0.95,
    drag: 0.985,
    minSteerFactor: 0.5,
    steerDeadzone: 0.1,
    hardTurnSideSpeed: 140,
    hardTurnForwardRatio: 0.7,
    slipFullSideSpeed: 220,
  );

  static const rammer = CarTuning(
    maxSpeed: 340,
    acceleration: 480,
    turnSpeed: 2.2,
    normalGrip: 0.93,
    driftGrip: 0.99,
    drag: 0.985,
    minSteerFactor: 0.4,
    steerDeadzone: 0.1,
    hardTurnSideSpeed: 110,
    hardTurnForwardRatio: 0.55,
    slipFullSideSpeed: 200,
  );

  static const bomb = CarTuning(
    maxSpeed: 380,
    acceleration: 500,
    turnSpeed: 2.0,
    normalGrip: 0.94,
    driftGrip: 0.99,
    drag: 0.985,
    minSteerFactor: 0.4,
    steerDeadzone: 0.1,
    hardTurnSideSpeed: 110,
    hardTurnForwardRatio: 0.55,
    slipFullSideSpeed: 200,
  );

  /// Per-type settings. `unlockTime` = survival seconds before the type can
  /// spawn; `weight` = relative spawn chance among unlocked types;
  /// `maxAlive` = cap on that type at once (also its pool size).
  static const enemyTypes = {
    EnemyType.chaser: EnemyTypeTuning(
      car: enemy,
      length: carLength,
      width: carWidth,
      unlockTime: 0,
      weight: 5,
      maxAlive: 14,
    ),
    EnemyType.bomb: EnemyTypeTuning(
      car: bomb,
      length: carLength,
      width: carWidth,
      unlockTime: 25,
      weight: 1.5,
      maxAlive: 3,
    ),
    EnemyType.police: EnemyTypeTuning(
      car: police,
      length: carLength,
      width: carWidth,
      unlockTime: 40,
      weight: 2,
      maxAlive: 4,
    ),
    EnemyType.rammer: EnemyTypeTuning(
      car: rammer,
      length: carLength,
      width: carWidth,
      unlockTime: 60,
      weight: 1.5,
      maxAlive: 3,
    ),
    EnemyType.truck: EnemyTypeTuning(
      car: truck,
      length: 66,
      width: 32,
      unlockTime: 90,
      weight: 1,
      maxAlive: 2,
    ),
  };

  // ---------------------------------------------------------------- Police
  /// Siren warning (arrow + sound) shown this long before a police car spawns.
  static const double policeWarningTime = 1.3;

  /// Light-bar colour swap interval.
  static const double policeLightInterval = 0.15;

  // ---------------------------------------------------------------- Rammer
  /// Distance to the player at which the rammer stops to aim.
  static const double rammerTriggerDistance = 330;
  static const double rammerAimTime = 0.8;

  /// Velocity kept per 60 fps frame while braking to aim.
  static const double rammerBrakeDrag = 0.86;
  static const double rammerAimTurnSpeed = 4.5;
  static const double rammerDashSpeed = 740;
  static const double rammerDashTime = 0.9;

  /// Chase time after a dash before it may aim again.
  static const double rammerCooldown = 1.6;

  /// Telegraph flash interval while aiming.
  static const double rammerFlashInterval = 0.09;

  // ---------------------------------------------------------------- Bomb car
  static const double bombBlastRadius = 150;
  static const double bombBlinkInterval = 0.25;

  /// Explosion size multiplier for the blast.
  static const double bombExplosionScale = 1.6;
  static const double shakeOnBomb = 0.8;

  // ---------------------------------------------------------------- Enemy AI
  /// Enemies aim at player.position + player.velocity * this (seconds).
  static const double enemyLeadTime = 0.25;

  /// Fraction of max speed an enemy already has when it spawns.
  static const double enemySpawnSpeedRatio = 0.5;

  /// Enemies farther than this from the player are recycled.
  static const double enemyDespawnDistance = 1600;

  // ---------------------------------------------------------------- Spawner
  /// Spawn distance = half the visible diagonal + this margin.
  static const double spawnMargin = 60;

  /// Seconds between spawns at the start and after [difficultyRampTime].
  static const double spawnIntervalStart = 2.6;
  static const double spawnIntervalMin = 0.7;

  /// Max simultaneous enemies at the start and after [difficultyRampTime].
  static const int maxEnemiesStart = 4;
  static const int maxEnemiesEnd = 14;

  /// Seconds of survival until difficulty reaches its end values.
  static const double difficultyRampTime = 150;

  /// Delay before the first spawn of a run.
  static const double firstSpawnDelay = 1.5;

  // ---------------------------------------------------------------- Physics extras
  /// When a car is above its max speed (nitro ended, knockback), speed decays
  /// toward max by this factor per 60 fps frame instead of snapping.
  static const double overspeedDecay = 0.97;

  // ---------------------------------------------------------------- Obstacles
  /// The arena is split into square chunks; each gets a deterministic random
  /// set of obstacles. Chunks near the camera are loaded, far ones recycled.
  static const double chunkSize = 640;
  static const int obstaclesPerChunkMin = 2;
  static const int obstaclesPerChunkMax = 5;

  /// Chunks within this distance of the visible area stay loaded.
  static const double chunkLoadMargin = 320;

  /// No obstacles within this radius of the run's start point.
  static const double obstacleSafeRadius = 360;

  /// Relative chance of each obstacle kind.
  static const double rockWeight = 3;
  static const double barrelWeight = 2;
  static const double coneWeight = 3;
  static const double oilWeight = 1.5;

  static const double rockRadius = 26;
  static const double barrelRadius = 15;
  static const double coneRadius = 10;
  static const double oilRadius = 48;

  /// Pool size per kind.
  static const int obstaclePoolPerKind = 50;

  /// How much of the player's speed into a rock is reflected (1 = stop, 2 = full bounce).
  static const double rockBounce = 1.5;

  /// Grip used for both grip modes while on oil (closer to 1 = slipperier).
  static const double oilGrip = 0.995;

  /// Oil keeps working this long after leaving the spill.
  static const double oilLingerTime = 1.2;

  // ---------------------------------------------------------------- Pickups
  static const double pickupInterval = 3.5;
  static const int maxPickups = 8;
  static const int pickupPoolSize = 24;
  static const double pickupRadius = 14;
  static const double pickupSpawnMinDistance = 220;
  static const double pickupSpawnMaxDistance = 460;
  static const double pickupLifetime = 14;

  /// Pickups blink during their last seconds.
  static const double pickupBlinkTime = 3;
  static const double pickupBlinkInterval = 0.12;

  static const double coinWeight = 5;
  static const double shieldWeight = 1.2;
  static const double repairWeight = 1;
  static const double nitroPickupWeight = 1.3;
  static const double magnetWeight = 1;

  /// Coins spawn in short lines.
  static const int coinLineMin = 3;
  static const int coinLineMax = 6;
  static const double coinLineSpacing = 34;
  static const int coinPickupValue = 2;

  static const double magnetDuration = 8;
  static const double magnetRadius = 380;
  static const double magnetPullSpeed = 560;

  /// Invulnerability after a shield absorbs a hit.
  static const double shieldBlockInvulnerable = 0.6;

  /// Visual rings around the player (radius, and shield size vs car length).
  static const double magnetRingRadius = 40;
  static const double shieldRingScale = 0.75;

  // ---------------------------------------------------------------- Nitro
  /// Charge per second (1 = full) normally and while drifting.
  static const double nitroChargeRate = 1 / 12;
  static const double nitroDriftChargeRate = 1 / 3.5;
  static const double nitroDuration = 1.6;
  static const double nitroSpeedScale = 1.5;
  static const double nitroAccelScale = 2.2;

  /// Exhaust flame particles per second while boosting.
  static const double nitroFlameRate = 45;
  static const double nitroFlameLife = 0.25;
  static const double nitroFlameRadius = 6;
  static const double nitroFlameSpeed = 160;
  static const double shakeOnNitro = 0.25;

  // ---------------------------------------------------------------- Drift bonus
  /// Drifting counts when slip is above [skidSlipThreshold] and speed is above this.
  static const double driftMinSpeedRatio = 0.4;
  static const double driftPointsPerSecond = 60;

  /// Drifts shorter than this earn nothing.
  static const double driftMinTime = 0.6;

  /// A drift ends after this long without slipping (short wobbles don't break it).
  static const double driftGraceTime = 0.3;

  // ---------------------------------------------------------------- Player HP
  static const int playerMaxHp = 3;
  static const double invulnerableTime = 1.0;

  /// Seconds per blink phase (visible/hidden) while invulnerable.
  static const double blinkInterval = 0.08;

  /// Speed added to the player away from the enemy on a hit.
  static const double knockbackSpeed = 320;

  // ---------------------------------------------------------------- Scoring
  static const double pointsPerSecond = 10;
  static const int coinsPerCrash = 5;
  static const int pointsPerCoin = 10;

  /// Crashes within this many seconds of each other build the combo.
  static const double comboWindow = 2.5;

  // ---------------------------------------------------------------- Skid marks
  /// slipAmount above which rear wheels leave marks.
  static const double skidSlipThreshold = 0.3;
  static const int skidSegments = 400;
  static const double skidFadeTime = 5.0;
  static const double skidWidth = 4;

  /// A new segment starts only after a wheel moved this far, so the ring
  /// buffer covers more distance.
  static const double skidMinSegmentLength = 10;

  /// Mark alpha (0..1) at slipAmount = 1; scales down with slip.
  static const double skidMaxAlpha = 0.55;

  /// Whether enemies also leave skid marks (shares the ring buffer).
  static const bool enemySkidMarks = true;

  /// Rear wheel positions, measured from the car's tail and centreline.
  static const double rearWheelFromTail = 8;
  static const double wheelInset = 4;

  // ---------------------------------------------------------------- Smoke
  static const int smokeParticles = 180;

  /// Puffs per second per rear wheel at slipAmount = 1.
  static const double smokeRate = 28;
  static const double smokeLife = 0.9;
  static const double smokeStartRadius = 5;
  static const double smokeEndRadius = 18;
  static const double smokeMaxAlpha = 0.35;

  /// Random speed given to each puff, and how fast it slows (per 60 fps frame).
  static const double smokeSpread = 40;
  static const double smokeDrag = 0.93;

  /// Fraction of the car's velocity a puff inherits.
  static const double smokeInheritVelocity = 0.15;

  // ---------------------------------------------------------------- Explosions
  static const int explosionParticles = 260;
  static const int sparksPerExplosion = 22;
  static const double sparkSpeedMin = 80;
  static const double sparkSpeedMax = 360;
  static const double sparkLifeMin = 0.35;
  static const double sparkLifeMax = 0.8;
  static const double sparkStartRadius = 7;
  static const double sparkEndRadius = 1.5;
  static const double sparkDrag = 0.9;

  static const int maxFlashes = 10;
  static const double flashLife = 0.22;
  static const double flashStartRadius = 18;
  static const double flashEndRadius = 90;

  /// Multiplier for the explosion when the player is wrecked.
  static const double bigExplosionScale = 2.0;

  // ---------------------------------------------------------------- Screen shake
  /// Shake "trauma" added (0..1). Offset grows with trauma².
  static const double shakeOnPlayerHit = 0.6;
  static const double shakeOnEnemyCrash = 0.35;
  static const double shakeOnPlayerWrecked = 1.0;
  static const double shakeMaxOffset = 18;

  /// Base angular frequency of the shake wobble (rad/s).
  static const double shakeFrequency = 55;

  /// Trauma lost per second.
  static const double shakeDecay = 1.6;

  /// Seconds between the player's wreck and the game-over screen.
  static const double gameOverDelay = 1.4;

  /// Death cam: time slows to [deathSlowMo] on the wreck, then eases back to
  /// normal over [deathSlowMoRecover] real seconds; the camera zooms in.
  static const double deathSlowMo = 0.25;
  static const double deathSlowMoRecover = 1.2;
  static const double deathCamZoom = 1.8;
  static const double deathCamSmoothing = 0.08;

  /// Zoom punch on multi-crashes: extra zoom per crash beyond the first.
  static const double comboZoomPunch = 0.06;
  static const double comboZoomPunchMax = 0.18;
  static const double zoomPunchDecay = 0.06; // per 60fps frame

  // ---------------------------------------------------------------- Indicators
  /// Distance of arrows from the screen edge (logical px).
  static const double indicatorMargin = 22;
  static const double indicatorSize = 14;

  /// Arrows fade/shrink for enemies farther than this off-screen distance.
  static const double indicatorFarDistance = 700;
  static const double indicatorMinAlpha = 0.35;
  static const double indicatorMinScale = 0.6;

  /// Police warning arrows: size multiplier and flash interval.
  static const double warningArrowScale = 1.6;
  static const double warningFlashInterval = 0.12;

  // ---------------------------------------------------------------- Audio
  static const double enginePitchIdle = 0.8;
  static const double enginePitchMax = 1.8;
  static const double engineVolumeIdle = 0.25;
  static const double engineVolumeMax = 0.5;

  /// Extra pitch from throttle input, so revving is heard before speed builds.
  static const double engineThrottlePitch = 0.15;

  static const double screechMaxVolume = 0.6;

  /// Fraction per 60 fps frame that the audio values ease toward targets.
  static const double screechSmoothing = 0.12;
  static const double engineSmoothing = 0.15;

  /// Screech stays silent below this slipAmount.
  static const double screechSlipThreshold = 0.15;

  static const double sfxHitVolume = 0.9;
  static const double sfxCrashVolume = 0.8;
  static const double sfxExplosionVolume = 0.7;
  static const double sfxCoinVolume = 0.5;
  static const double sfxSirenVolume = 0.55;
  static const double sfxPowerupVolume = 0.6;
  static const double sfxNitroVolume = 0.7;
  static const double sfxShieldVolume = 0.7;

  /// Fade time when loops are silenced (game over / app paused), in ms.
  static const int loopFadeMs = 250;

  /// Music: three synced layers mixed by intensity (0..1).
  static const double musicBaseVolume = 0.32;
  static const double musicDrumsVolume = 0.42;
  static const double musicLeadVolume = 0.3;
  static const double musicMenuVolume = 0.22; // base layer only
  static const double musicPausedVolume = 0.08;
  static const double musicSmoothing = 0.03; // per 60fps frame
  static const int musicFadeMs = 600;

  /// Intensity mix: share of enemies alive vs. current cap, combo, run time.
  static const double intensityEnemyWeight = 0.5;
  static const double intensityComboWeight = 0.3;
  static const double intensityTimeWeight = 0.2;
  static const double intensityFullCombo = 3; // combo that maxes its share
  static const double intensityFullTime = 120; // seconds

  /// Layer fade-in ranges over intensity.
  static const double drumsInFrom = 0.25, drumsInTo = 0.45;
  static const double leadInFrom = 0.55, leadInTo = 0.8;

  // ---------------------------------------------------------------- Haptics
  /// Shortest gap between vibrations, so chain crashes don't buzz nonstop.
  static const double hapticMinInterval = 0.07;

  // ---------------------------------------------------------------- HUD
  /// How long the combo popup stays up (seconds).
  static const double comboPopupTime = 1.2;

  /// Height reserved for the HUD row; debug widgets sit below it.
  static const double hudRowHeight = 56;
  static const double hudPadding = 12;
  static const double hudFontSize = 20;
  static const double hudIconSize = 22;
  static const double comboFontSize = 30;

  /// Vertical position of the combo popup (-1 top … 1 bottom).
  static const double comboPopupY = -0.55;

  /// Vertical position of the live drift counter.
  static const double driftCounterY = -0.42;

  // ---------------------------------------------------------------- Car body
  /// Placeholder body size of a car (length along the nose, width).
  static const double carLength = 44;
  static const double carWidth = 24;

  /// Windshield stripe, so the nose direction is readable on a plain rectangle.
  static const double windshieldOffset = 0.62; // fraction of length from tail
  static const double windshieldDepth = 7;
  static const double windshieldInset = 3;

  // ---------------------------------------------------------------- Camera
  /// Look-ahead = velocity * this (seconds of travel ahead of the car).
  static const double lookAheadFactor = 0.35;

  /// How fast the look-ahead offset catches up (fraction per 60 fps frame).
  static const double lookAheadSmoothing = 0.08;

  /// Cap on camera movement speed (units/s) handed to camera.follow. Smoothing
  /// comes from the look-ahead easing; this only has to stay above car speed
  /// plus screen-shake motion, or the shake gets clipped.
  static const double cameraMaxSpeed = 3000;

  /// Zoom at standstill and at max speed (speed zoom).
  static const double zoomAtRest = 1.4;
  static const double zoomAtMaxSpeed = 1.1;

  /// How fast zoom eases to its target (fraction per 60 fps frame).
  static const double zoomSmoothing = 0.04;

  // ---------------------------------------------------------------- Ground
  static const double gridCellSize = 80;

  /// Every Nth line is drawn thicker / brighter.
  static const int gridMajorEvery = 5;
  static const double gridMinorStroke = 1;
  static const double gridMajorStroke = 2.5;

  // ---------------------------------------------------------------- Controls
  static const double joystickSize = 140;
  static const double joystickKnobRadius = 30;
  static const double joystickMarginLeft = 36;
  static const double joystickMarginBottom = 56;

  static const double driftButtonSize = 96;
  static const double driftButtonMarginRight = 36;
  static const double driftButtonMarginBottom = 76;

  /// Nitro button sits above the drift button.
  static const double nitroButtonSize = 78;
  static const double nitroButtonGap = 18;
  static const double nitroRingWidth = 6;

  // ---------------------------------------------------------------- Debug
  static const bool debugOverlayOnAtStart = true;

  /// How often the debug overlay text refreshes (seconds).
  static const double debugRefreshInterval = 0.1;
  static const int fpsWindowFrames = 60;
}

/// Soft flat palette shared by HUD, menus and effects. Sprite colours live in
/// tool/art/art_palette.dart and use the same base hues:
/// ink 2B2D42 · cream FFF4E0 · sunflower FFC857 · teal 4ECDC4 · coral FF6B6B
/// · lilac A29BFE · sky 5DADE2 · mint 7BD389.
class Palette {
  Palette._();

  static const ink = Color(0xFF2B2D42);
  static const cream = Color(0xFFFFF4E0);
  static const sunflower = Color(0xFFFFC857);
  static const teal = Color(0xFF4ECDC4);
  static const coral = Color(0xFFFF6B6B);
  static const lilac = Color(0xFFA29BFE);
  static const sky = Color(0xFF5DADE2);
  static const mint = Color(0xFF7BD389);

  // Effects (default colours; arenas override skid + smoke).
  static const skidMark = Color(0xFF1C1D29);
  static const smoke = Color(0xFFE6E8F0);
  static const sparkHot = Color(0xFFFFE8A3);
  static const sparkWarm = Color(0xFFFF9F45);
  static const sparkDark = Color(0xFF6D7A99);
  static const flash = Color(0xFFFFF4E0);
  static const indicator = coral;
  static const policeWarning = Color(0xFFFF4D5E);
  static const rammerAim = Color(0xFFFFFFFF);
  static const shieldRing = Color(0xCC5DADE2);
  static const magnetRing = Color(0x55FF6B6B);
  static const nitroFlameA = Color(0xFF8FE3FF);
  static const nitroFlameB = lilac;

  // HUD (sits on light and dark ground, so text always has a shadow).
  static const hudText = cream;
  static const hudShadow = Color(0xB32B2D42);
  static const hudHpFull = coral;
  static const hudHpEmpty = Color(0x592B2D42);
  static const hudCoin = sunflower;
  static const hudChip = Color(0x8C2B2D42);
  static const comboText = Color(0xFFFF9F45);
  static const driftPopup = teal;
  static const pickupPopup = mint;
  static const pickupShield = sky;
  static const pickupMagnet = coral;

  // On-screen controls.
  static const joystickBase = Color(0x4D2B2D42);
  static const joystickKnob = Color(0xE6FFF4E0);
  static const driftButtonIdle = Color(0x662B2D42);
  static const driftButtonPressed = Color(0xE6FF9F45);
  static const driftButtonText = cream;
  static const nitroButtonEmpty = Color(0x662B2D42);
  static const nitroButtonReady = Color(0xE6A29BFE);
  static const nitroRing = lilac;

  // Menus.
  static const gameOverScrim = Color(0xD92B2D42);
  static const menuTitle = sunflower;
  static const menuText = cream;
  static const menuSubtle = Color(0xB3FFF4E0);
  static const gameOverTitle = coral;
  static const restartButton = sunflower;
  static const restartButtonText = ink;
  static const card = Color(0xFF3A3D57);
  static const cardSelected = Color(0xFF4A4E69);
  static const cardOutline = sunflower;
  static const statBar = teal;
  static const statBarEmpty = Color(0x33FFF4E0);
  static const locked = Color(0x80FFF4E0);

  static const spriteShadow = Color(0x472B2D42);

  static const debugBackground = Color(0x992B2D42);
  static const debugText = Color(0xFF9CFF9C);
}
