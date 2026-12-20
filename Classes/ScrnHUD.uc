// NB! HUD is spawned locally on the client, never replicated.
// HUD does not exist on a dedicated server.
// On listen server, exists only for the host player.
// Even on the client: Role = ROLE_Authority, RemoteRole = ROLE_None.
// The replication block does not work - nowhere to replicate.
// The simulated keyword is redundant and misleading - all functions are executed on the client
// because the client is the authority for the HUD.
class ScrnHUD extends SRHUDKillingFloor
    config (ScrnUser);

#exec OBJ LOAD FILE=ScrnTex.utx
#exec OBJ LOAD FILE=ScrnAch_T.utx
#exec OBJ LOAD FILE=KFStoryGame_Tex.utx

//var byte colR, colG, colB;

var localized string strCowboyMode;

var array<localized string> HudStyles;
var const byte HUDSTL_CLASSIC;
var const byte HUDSTL_MODERN;
var const byte HUDSTL_COOL;
var const byte HUDSTL_COOL_LEFT;
var config byte HudStyle;

var array<localized string> BarStyles;
var const byte BARSTL_CLASSIC;
var const byte BARSTL_MODERN;
var const byte BARSTL_MODERN_EX;
var const byte BARSTL_COOL;
var config byte BarStyle;
var deprecated byte PlayerInfoVersionNumber;
var config float PlayerInfoScale, PlayerInfoOffset;  // BarScale

var config int                  MinMagCapacity; //don't show low ammo warning, if weapon magazine smaller than this
var config float                LowAmmoPercent;
var config bool                 bLowAmmoColorSwitch;
// set inside CalculateAmmo()
var transient bool              bLowAmmo;
var transient float             WeaponChargePct; //0..1
var transient int               WeaponMaxCharge;
var transient float             MaxAmmoSecondary; // including perk bonus
var transient int               CurMagAmmo;
var transient bool              bHasLeftGun;
var transient int               CurLeftGunAmmo; // for dual wield: ammo in the left gun. CurMagAmmo displays total ammo in both guns
var transient bool              bLeftGunLowAmmo;
var transient bool              bRightGunLowAmmo;

var config bool                 bShowCowboyMode;
var() texture                   texCowboy;
var() config float              CowboyTileWidth;
var() float                     CowboyTileY;

var()   SpriteWidget            BlamedIcon;
var     float                   BlamedIconSize;

var()   SpriteWidget            SingleNadeIcon;

var()   SpriteWidget            SpeedBG;
var()   SpriteWidget            SpeedIcon;
var()   NumericWidget           SpeedDigits;

var()   SpriteWidget            LeftGunAmmoBG;
var()   SpriteWidget            LeftGunAmmoIcon;
var()   NumericWidget           LeftGunAmmoDigits;


// configurable variables from ScrnBuyMenuSaleList
var globalconfig color TraderGroupColor, TraderActiveGroupColor, TraderSelectedGroupColor;
var globalconfig Color TraderPriceButtonColor, TraderPriceButtonDisabledColor, TraderPriceButtonSelectedColor;

var protected class<ScrnScoreBoard> ScrnScoreBoardClass; // modder friendly interface
var transient bool bScoreboardSnapshotTaken;

// vars below are set inside LinkActors()
var protected transient class<ScrnVeterancyTypes> ScrnPerk;
var private transient class<KFVeterancyTypes> PrevPerk;
var protected transient ScrnPlayerController ScrnPC;
var protected transient ScrnHumanPawn ScrnPawnOwner; // ScrN Pawn we are playing or spectating
var protected transient KFWeapon OwnerWeapon;
var protected transient class<KFWeapon> OwnerWeaponClass;
var protected transient ScrnGameReplicationInfo ScrnGRI;
var protected transient ScrnCustomPRI ScrnPRI;
var protected transient bool bSpecialPortrait; // if true, then player's avatar is drawn instead of character
var protected transient bool bSpectating; // are we spectating?
var protected transient bool bSpectatingScrn; // are we spectating ScrnHumanPawn
var protected transient bool bSpectatingZED; // are we spectating KFMonster
var protected transient bool bCoolHudActive; // is new hud active atm?
var protected transient byte WaveEndRule;
var private transient int ResSizeX, ResSizeY;

var HudOverlay PerkOverlay;
var Material   CriticalOverlay;
var transient float CriticalOverlayTimer;

var config byte SpecHeaderFont;
var localized string strFollowing;
var localized string strTrader, strReachTrader1, strReachTrader2;
var localized string strMax;
var localized string strEarnDosh, strGrabDosh, strGrabAmmo, strKillBoss, strReachTrader, strStayAtTrader;
var localized string strSurvived;

var bool bCoolHud, bCoolHudLeftAlign;
var config float CoolHudScale;
var config float CoolHudAmmoOffsetX, CoolHudAmmoOffsetY, CoolHudAmmoScale;
var bool bCoolHudTeamColor;
var color CoolHudColor, CoolHudAmmoColor;
var config byte PerkStarsMax;
var config bool bShowLeftGunAmmo;
var Material CoolBarBase,CoolBarOverlay;
var int CoolBarSize, CoolHealthBarTop, CoolHealthBarHeight;
var color HealthBarColor, HealingBarColor, FullHealthColor, OverchargeHealthColor;
var color LowHealthColor, PoisonHealthColor, FullHealingColor;
var color SwitchDigitColors[2];
var transient byte SwitchDigitColorIndex;
var color ArmorBarColor, BigArmorColor;
var color ItemNotReadyColor, ItemChargingColor;
var float CoolPerkToBarSize, CoolStarToBarSize, CoolStarAngleRad, CoolPerkOffsetY, CoolPerkLevelOffsetY;
var float CoolIconToBarSize;
var transient bool bHealthFadeOut;
var transient float HealthFading;
var protected transient int OldHealth, OldArmor;
var config float CoolHealthFadeOutTime;
var localized string strBonusLevel;
var()   NumericWidget           CoolPerkLevelDigits;
var()   SpriteWidget            CoolCashIcon;
var()   NumericWidget           CoolCashDigits;
var Color LowAmmoColor;
var Color NoAmmoColor;
var float SmoothBarRate;

var transient float PulseAlpha;
var float PulseRate;

var transient byte BlinkAlpha;
var transient float BlinkPhase;
var float BlinkRate;

var transient bool bDrawingBonusLevel, bXPBonusFadingOut, bXPBonusFadingIn;
var transient float CoolPerkAlpha;
var transient float XPBonusNextPlaseTime, XPBonusFadeTime;

var float XPLevelShowTime, BonusLevelShowTime, XPBonusFadeRate;

var protected transient float MsgTopY; // top Y coordinate up upper console message displayed on the HUD

enum EScrnEffect {
    EFF_NONE,
    EFF_PULSE,
    EFF_BLINK
};

struct SHitInfo
{
    var string Text;
    var float LastHit;
};

struct DamageInfo
{
    var int Damage;
    var float HitTime;
    var Vector HitLocation;
    var byte DamTypeNum;
    var float RandX, RandY;
    var color FontColor;
};

const DAMAGEPOPUP_COUNT = 32;
var DamageInfo DamagePopups[32];
var int NextDamagePopupIndex;
var Color DamColorHeadshot, DamColorFire, DamColorPlayer, DamColorHigh, DamColorMid, DamColorLow, DamColorZero;


const DAM_HIDE      = 0;
const DAM_COMBO     = 1;
const DAM_FULL      = 2;
var config byte ShowDamages;
var byte DamagePopupFont;
var config int DamageFontAdjust;
var config float DamagePopupFadeOutTime;

var config bool bShowSpeed;
var config float SpeedometerX, SpeedometerY;
var config byte SpeedometerFont;
var config bool bDoorMessages;
var config int MessageFontAdjust;

var bool bHidePlayerInfo;

var class<KFMonster> BlamedMonsterClass;
var float BlameCountdown;
var float BlameDrawDistance; // max distance to draw a turn on blamed pawn's head

var config bool bDrawSpecDeaths;
var bool bDrawSpecWaveInfo;
var config bool bSpecDrawWeapons;
var config float SpecWeaponsScale, SpecWeaponsRightOffsetX, SpecWeaponsCenterOffsetY;


var Color WhiteAlphaColor; // white color with applied KFHUDAlpha. It is safe to use default.WhiteAlphaColor as well
var array<color> PerkColors;
var color TeamColors[2]; // moved from TSCHUD
var color TextColors[2];
var Texture Boxes[2];

var localized string strPendingItems;
var material ChatIcon;

var Material WaveCircleClockBG[2];
var Material WaveCircleBG[2];

var bool bZedHealthShow;
var bool bDebugSpectatingHUD;

var config bool bShowMarks;
var config float MarkIconSize;
var config byte MarkFont;
struct SMark {
    var KFPlayerReplicationInfo Sender;
    var Actor Target;
    var bool bIgnoreTarget;
    var vector Location;
    var String Caption;
    var String Description;
    var byte MarkGroup;
    var byte MarkType;
    var Color Color;
    var float MarkLife;
    var float PulseUntil;
};
var array<SMark> Marks;
// mark groups (0..F)
const MARK_ENEMIES      = 0;
const MARK_PLAYERS      = 1;
const MARK_LOCATIONS    = 2;
const MARK_ITEMS        = 3;
// mark types. 4 msb is the group, 4 lsb - item index within the group
var const int MARK_ENEMY;
var const int MARK_FLESHPOUND;
var const int MARK_SCRAKE;
var const int MARK_LASTZED;
var const int MARK_BOSS;
var const int MARK_PLAYER;
var const int MARK_MEDIC;
var const int MARK_CAMP;
var const int MARK_LOBBY;
var const int MARK_DEBUGLOC;
var const int MARK_PICKUP;
var const int MARK_AMMO;
var const int MARK_WEAPON;
var const int MARK_ARMOR;
var const int MARK_HEALTH;
var const int MARK_BASE;
var const int MARK_TRADER;
var const int MARK_DOOR;
var array<Color> MarkColors;
var Material MarkIcon;
var float MaxMarks;
var Color MarkEnemyColor;
var Color MarkPlayerColor;
var float MarkLifeDefault, MarkLifeNoTarget, MarkLifePlayer, MarkLifeLocation;
var localized string strBaseMark, strTraderMark, strDoorMark;

var Material ObjBackground;
var Material ObjProgressBar;
var Material ObjStrike;
var transient int ObjFontSize;
var transient float ObjLeft, ObjTop, ObjWidth, ObjHeight;
var transient byte LastDialogueCounter;
var transient bool bDialogueFading;

var float DoorBarScaleX, DoorBarScaleY;

function PostBeginPlay()
{
    super.PostBeginPlay();

    // prevent using spedometer as crosshair
    if ( SpeedometerX > 0.4 && SpeedometerX < 0.6
            && SpeedometerY > 0.4 && SpeedometerY < 0.6 ) {
        SpeedometerX = 0.985;
        SpeedometerY = 0.80;
        PlayerOwner.ClientMessage("HUD Cheat Prevention: Speedometer position set to default");
    }

    if ( MyColorMod==None ) {
        MyColorMod = ColorModifier(Level.ObjectPool.AllocateObject(class'ColorModifier'));
        MyColorMod.AlphaBlend = True;
        MyColorMod.Color.R = 255;
        MyColorMod.Color.B = 255;
        MyColorMod.Color.G = 255;
    }

    SpecHeaderFont = clamp(SpecHeaderFont, 0, 1);

    // force update
    SetHudStyle(HudStyle);
    SetBarStyle(BarStyle);
}

function Destroyed()
{
    if (PerkOverlay != none) {
        PerkOverlay.Destroy();
        PerkOverlay = none;
    }

    if (MyColorMod != none) {
        Level.ObjectPool.FreeObject(MyColorMod);
        MyColorMod = none;
    }

    super.Destroyed();
}

// Draw Health Bars for damage opened doors.
function DrawDoorHealthBars(Canvas C)
{
    local KFDoorMover DamageDoor;
    local vector CameraLocation, CamDir, TargetLocation, HBScreenPos;
    local rotator CameraRotation;
    local name DoorTag;
    local int i;
    local float Distance;

    if( PawnOwner==None )
        return;

    if ( (Level.TimeSeconds>LastDoorBarHealthUpdate) || (Welder(PawnOwner.Weapon)!=none && PlayerOwner.bFire==1) )
    {
        Distance = 300.00;
        //while holding welder door health bars are visible from longer distance
        if ( ScrnPerk != none && Welder(PawnOwner.Weapon) != none) {
            Distance *= ScrnPerk.static.GetDoorHealthVisibilityScaling(KFPRI, PawnOwner);
        }

        DoorCache.Length = 0;

        foreach CollidingActors(class'KFDoorMover', DamageDoor, Distance, PlayerOwner.CalcViewLocation)
        {
            if ( DamageDoor.WeldStrength<=0 )
                continue;

            DoorCache[DoorCache.Length] = DamageDoor;

            C.GetCameraLocation(CameraLocation, CameraRotation);
            TargetLocation = DamageDoor.WeldIconLocation;
            TargetLocation.Z = CameraLocation.Z;
            CamDir    = vector(CameraRotation);

            if ( Normal(TargetLocation - CameraLocation) dot Normal(CamDir) >= 0.1 && DamageDoor.Tag != DoorTag && FastTrace(DamageDoor.WeldIconLocation - ((DoorCache[i].WeldIconLocation - CameraLocation) * 0.25), CameraLocation) )
            {
                HBScreenPos = C.WorldToScreen(TargetLocation);
                DrawDoorBar(C, HBScreenPos.X, HBScreenPos.Y, DamageDoor.WeldStrength / DamageDoor.MaxWeld, 255);
                DoorTag = DamageDoor.Tag;
            }
        }
        LastDoorBarHealthUpdate = Level.TimeSeconds+0.2;
    }
    else
    {
        for ( i = 0; i < DoorCache.Length; i++ )
        {
            if ( DoorCache[i].WeldStrength<=0 )
                continue;
             C.GetCameraLocation(CameraLocation, CameraRotation);
            TargetLocation = DoorCache[i].WeldIconLocation;
            TargetLocation.Z = CameraLocation.Z;
            CamDir    = vector(CameraRotation);

            if ( Normal(TargetLocation - CameraLocation) dot Normal(CamDir) >= 0.1 && DoorCache[i].Tag != DoorTag && FastTrace(DoorCache[i].WeldIconLocation - ((DoorCache[i].WeldIconLocation - CameraLocation) * 0.25), CameraLocation) )
            {
                HBScreenPos = C.WorldToScreen(TargetLocation);
                DrawDoorBar(C, HBScreenPos.X, HBScreenPos.Y, DoorCache[i].WeldStrength / DoorCache[i].MaxWeld, 255);
                DoorTag = DoorCache[i].Tag;
            }
        }
    }
}

function DrawDoorBar(Canvas C, float XCentre, float YCentre, float BarPercentage, byte BarAlpha)
{
    local float TextWidth, TextHeight;
    local string IntegrityText;

    IntegrityText = int(FClamp(BarPercentage,0.f,1.f) * 100) $ "%";

    if ( !bLightHud ) {
        C.SetDrawColor(255, 255, 255, KFHUDAlpha);
        C.Style = ERenderStyle.STY_Alpha;
        C.SetPos(XCentre - ((DoorWelderBG.USize * DoorBarScaleX) / 2) , YCentre - ((DoorWelderBG.VSize * DoorBarScaleY) / 2));
        C.DrawTileScaled(DoorWelderBG, DoorBarScaleX, DoorBarScaleY);
    }

    C.DrawColor = TeamColors[TeamIndex];

    C.Font = LoadSmallFontStatic(4);
    C.StrLen(IntegrityText, TextWidth, TextHeight);
    C.SetPos(XCentre + 5 , YCentre - (TextHeight / 2.4));
    C.DrawTextClipped(IntegrityText);

    C.SetPos((XCentre - 5) - 64, YCentre - 24);
    C.Style = ERenderStyle.STY_Alpha;
    C.DrawTile(DoorWelderIcon, 64, 48, 0, 0, 256, 192);
}



function DrawCowboyMode(Canvas C)
{
    C.SetDrawColor(255, 64, 64, KFHUDAlpha);
    C.SetPos(0.5 * C.ClipX * (1.0 - CowboyTileWidth), C.ClipY * CowboyTileY);
    C.DrawTile(texCowboy, C.ClipX * CowboyTileWidth, 64 * (C.ClipX * CowboyTileWidth)/512.0, 0, 0, 512, 64);
}

function int GetCurrentSpeed()
{
    local vector Velocity2D;

    if (PawnOwner == none)
        return 0;

    Velocity2D = PawnOwner.Velocity;
    Velocity2D.Z = 0;
    return round(VSize(Velocity2D));
}

function int GetMaxSpeed()
{
    // GroundSpeed is replicated to owner pawn only
    if (PawnOwner == none || PlayerOwner.Pawn != PawnOwner)
        return 0;
    return round(PawnOwner.GroundSpeed);
}

function string GetSpeedStr(Canvas C)
{
    local string s;
    local int Speed;

    s = string(GetCurrentSpeed());
    Speed = GetMaxSpeed();
    if (Speed > 0) {
        s $= "/" $ Speed;
    }

    if ( Speed > 240 ) {
        // speed bonus - in blue
        C.DrawColor.R = 0;
        C.DrawColor.G = 100;
        C.DrawColor.B = 255;
    }
    else if ( Speed > 200 ) {
        // melee speed - in green
        C.DrawColor.R = 0;
        C.DrawColor.G = 206;
        C.DrawColor.B = 0;
    }
    else {
        // red
        C.DrawColor.R = 255;
        C.DrawColor.G = 64;
        C.DrawColor.B = 64;
    }
    C.DrawColor.A = KFHUDAlpha;
    return s;
}


function DrawCookingBar(Canvas C)
{
    //local inventory inv;
    local ScrnFrag aFrag;
    local float MyBarPercentage;
    local float MyBarLength, MyBarHeight, PosX, PosY;
    local float colR, colG;

    if ( KFPawn(PawnOwner) == none )
        return;

    aFrag = ScrnFrag(KFPawn(PawnOwner).SecondaryItem);
    if ( aFrag == none || !aFrag.bCooking)
        return;

    if ( ScrnPerk == none || !ScrnPerk.static.CanShowNadeCookingBar(KFPRI) )
        return;

    MyBarPercentage = 1.0 - fclamp((aFrag.CookExplodeTimer - Level.TimeSeconds)
        / class'ScrnNade'.default.ExplodeTimer, 0, 1);

    MyBarLength = C.ClipX * 0.2;
    MyBarHeight = 12;
    PosX = (C.ClipX - MyBarLength) / 2;
    PosY = C.ClipY * 0.8; //bottom center

    //border
    C.SetPos(PosX, PosY);
    C.SetDrawColor(192, 192, 192, KFHUDAlpha);
    C.DrawTileStretched(WhiteMaterial, MyBarLength, MyBarHeight);

    //fill
    C.SetPos(PosX + 1.0, PosY + 1.0);
    // green -> yellow -> red
    if ( MyBarPercentage > 0.5 )
        colR = 255;
    if ( MyBarPercentage < 0.75 )
        colG = 255;
    C.SetDrawColor(colR, colG, 0, KFHUDAlpha);
    C.DrawTileStretched(WhiteMaterial, (MyBarLength - 2.0) * MyBarPercentage, MyBarHeight - 2.0);
}


function DrawEndGameHUD(Canvas C, bool bVictory)
{
    super.DrawEndGameHUD(C, bVictory);
    //display end-game achievements
    C.Reset();
    DisplayLocalMessages(C);
}

function DrawStoryHUDInfo(Canvas C)
{
    if (ScrnGRI == none) {
        if (KF_StoryGRI(Level.GRI) != none) {
            super(HUD_StoryMode).DrawStoryHUDInfo(C);
        }
        return;
    }

    if (ScrnGRI.DialogueType == ScrnGRI.DT_NONE && Dialogues.Length == 0)
        return;

    if (ScrnGRI.DialogueType == ScrnGRI.DT_NONE) {
        if (!bDialogueFading) {
            bDialogueFading = true;
            Dialogues[0].FirstDisplayedTime = Level.TimeSeconds;  // fade out
        }
    }
    else if (LastDialogueCounter != ScrnGRI.DialogueCounter && ScrnGRI.DialogueText != none) {
        LastDialogueCounter = ScrnGRI.DialogueCounter;

        if (Dialogues.Length == 0) {
            Dialogues.insert(0, 1);
            Dialogues[0].ScreenPos.Horizontal = 0.01;
            Dialogues[0].ScreenPos.Vertical = 0.01;
            Dialogues[0].ScreenAlignment = Left;
            Dialogues[0].ScreenScaleStyle = Stretched;
            Dialogues[0].BackGroundMat = Boxes[TeamIndex];

        }
        CurrentDlgIndex = 0;
        bDialogueFading = false;
        FillScrnDialogue(C, Dialogues[0]);
        CalculateDialogueWrappingData(C);
        Dialogues[0].bWrapped = true;
    }

    if (!DrawScrnDialogue(C, Dialogues[0])) {
        Dialogues.remove(0, 1);
    }
}

function FillScrnDialogue(Canvas C, out SDialogueRenderInfo Dlg)
{
    Dlg.bFirstDisplay = true;
    Dlg.Duration = ScrnGRI.DialogueDuration;
    Dlg.FirstDisplayedTime = Level.TimeSeconds + Dlg.Duration;  // display until

    Dlg.Opacity = KFHUDAlpha;
    Dlg.Message = class'ScrnF'.static.StripColorTags(ScrnGRI.DialogueText.GetString());

    Dlg.Speaker = "";
    Dlg.Portrait = none;
    switch (ScrnGRI.DialogueType) {
        case ScrnGRI.DT_PLAYER:
            if (ScrnGRI.DialoguePRI != none)  {
                Dlg.Speaker = class'ScrnF'.static.PlainPlayerName(ScrnGRI.DialoguePRI);
                Dlg.Portrait = ScrnGRI.DialoguePRI.GetPortrait();
            }
            break;

        case ScrnGRI.DT_TRADER:
            Dlg.Speaker = TraderString;
            Dlg.Portrait = TraderPortrait;
            break;
    }
}

function bool DrawScrnDialogue(Canvas C, out SDialogueRenderInfo Dlg)
{
    local float HeaderX,HeaderY;
    local float BackgroundOffset;
    local int i;
    local AbsoluteCoordsInfo coords;
    local float XL,YL;
    local float BGSizeX,BGSizeY;
    local float PortraitSizeX,PortraitSizeY;
    local float PortraitAspect;

    if (KFGRI != none && KFGRI.EndGameType > 0)
        return false;  // game has ended

    if (Level.TimeSeconds > Dlg.FirstDisplayedTime) {
        Dlg.Opacity = min(250 - 125 * (Level.TimeSeconds - Dlg.FirstDisplayedTime), KFHUDAlpha);
    }

    if (Dlg.Opacity <= 0)
        return false;

    C.Font = GetFontSizeIndex(C,-2);
    C.StrLen(Dlg.Speaker,HeaderX,HeaderY);
    C.SetPos(0, 0);

    C.Style = ERenderStyle.STY_Alpha;

    // Calculate background offset in relation to text
    backgroundOffset = DialogueBackground.PosY * C.ClipY;

    // Calculate absolute drawing coordinates (mostly for text widget)
    DialogueCoords.X = Dlg.ScreenPos.Horizontal;
    DialogueCoords.Y = Dlg.ScreenPos.Vertical;

    coords.PosX = DialogueCoords.X * C.ClipX;
    coords.PosY = DialogueCoords.Y * C.ClipY;
    coords.height = DialogueCoords.YL * C.ClipY;

    BGSizeY = coords.height + backgroundOffset * 2;

    if (Dlg.Portrait != none) {
        PortraitAspect = float(Dlg.Portrait.MaterialUSize()) / float(Dlg.Portrait.MaterialVsize());
        // make sure the protrait is scaled to the background widget
        PortraitSizeY = FMin(Dlg.Portrait.MaterialVsize(), BGSizeY);
        PortraitSizeX = PortraitSizeY * PortraitAspect;
    }

    coords.width = DialogueCoords.XL * C.ClipX;

    // Draw the background
    C.DrawColor = WhiteColor;
    C.DrawColor.A = Dlg.Opacity;

    BGSizeX = coords.width + backgroundOffset * 2;
    coords.PosX -= PortraitSizeX/2;
    coords.PosY -= BGSizeY/2;
    coords.PosX = FClamp(coords.PosX, FMax(coords.PosX, PortraitSizeX), C.ClipX - BGSizeX);
    coords.PosY = FClamp(coords.PosY, 0, C.ClipY - BGSizeY);

    C.SetPos(coords.PosX, coords.PosY);

    if(Dlg.ScreenScaleStyle == Stretched) {
        C.DrawTileStretched(Dlg.BackGroundMat, BGSizeX, BGSizeY);
    }
    else {
        C.DrawTileScaled(Dlg.BackGroundMat, BGSizeX / Dlg.BackGroundMat.MaterialUSize(),
                BGSizeY / Dlg.BackGroundMat.MaterialVSize());
    }

    // Draw title
    C.Font = GetFontSizeIndex(C,-2);
    DialogueTitleWidget.text = Dlg.Speaker;
    DialogueTitleWidget.Tints[0] = TextColors[TeamIndex];
    DialogueTitleWidget.Tints[0].A = Dlg.Opacity;
    DialogueTitleWidget.Tints[1] = DialogueTitleWidget.Tints[0];
    DrawTextWidgetClipped(C, DialogueTitleWidget, coords, XL, YL);

    // Draw each line individually
    DialogueTextWidget.OffsetY = 1.5*YL + DialogueTitleWidget.OffsetY;
    YL = 0;
    for (i = 0; i < WrappedDialogue.Length; ++i) {
        DialogueTextWidget.text = WrappedDialogue[i];
        DialogueTextWidget.Tints[0] = TextColors[TeamIndex];
        DialogueTextWidget.Tints[0].A = Dlg.Opacity;
        DialogueTextWidget.Tints[1] =  DialogueTextWidget.Tints[0];

        if (WrappedDialogue[i] != "") {
            DrawTextWidgetClipped(C, DialogueTextWidget, coords, XL, YL);
        }
        else {
            YL /= 2;
        }
        DialogueTextWidget.OffsetY += YL;
    }

    C.Style = ERenderStyle.STY_Normal;
    C.DrawColor = WhiteColor;
    C.DrawColor.A = Dlg.Opacity;
    C.SetPos(coords.PosX - PortraitSizeX, coords.PosY);
    if (Dlg.BinkPortrait != none && Dlg.BinkPortrait.MenuMovie != none && Dlg.BinkPortrait.MenuMovie.IsPlaying()) {
        C.DrawTileScaled(Dlg.BinkPortrait.MenuMovie, PortraitSizeX / Dlg.BinkPortrait.MenuMovie.GetWidth(),
                PortraitSizeY / Dlg.BinkPortrait.MenuMovie.GetHeight());
    }
    else if (Dlg.Portrait != none) {
        C.DrawTileScaled(Dlg.Portrait,PortraitSizeX / Dlg.Portrait.MaterialUSize(),
                PortraitSizeY / Dlg.Portrait.MaterialVSize());
    }

    return true;
}

function DrawDialogue(Canvas C)
{
    if (CurrentDlgIndex >= Dialogues.length)
        return;

    if (Dialogues[CurrentDlgIndex].Opacity < 3) {
        // The dialogue is about to be removed.
        // Remove it here and fix the next one.
        Dialogues.Remove(CurrentDlgIndex, 1);
        // See, Tripwire, it is called "recursion".
        // It prevents writing the same code multiple times.
        DrawDialogue(C);
        return;
    }

    if (!Dialogues[CurrentDlgIndex].bFirstDisplay) {
        Dialogues[CurrentDlgIndex].Speaker = class'ScrnF'.static.StripColorTags(Dialogues[CurrentDlgIndex].Speaker);
    }

    super.DrawDialogue(C);
}

function bool IsStoryDialogActive()
{
    return !bShowScoreBoard && CurrentDlgIndex < Dialogues.Length && Dialogues[CurrentDlgIndex].Opacity > 0;
}

function DrawHudPassA(Canvas C)
{
    DrawStoryHUDInfo(C);
    DrawDoorHealthBars(C);
    if (bShowCowboyMode && ScrnPawnOwner != none && ScrnPawnOwner.bCowboyMode && !bShowScoreBoard && !bSpectating
            && !IsStoryDialogActive()) {
        DrawCowboyMode(C);
    }

    if ( bCoolHudActive ) {
        // draw new HUD
        DrawCoolHud(C);
        // some old HUD items
        if ( HealthFading > 5 ) {
            if ( bCoolHudLeftAlign ) {
                HealthDigits.OffsetX = 64*(CoolHudScale-2) - 4*CoolHudScale - 48;
                ArmorDigits.OffsetX = 128*(CoolHudScale-2) + 4*CoolHudScale + 32;
                HealthDigits.OffsetY = -72*CoolHudScale + 16;
                ArmorDigits.OffsetY = HealthDigits.OffsetY;
            }
            HealthIcon.Tints[0].A = HealthFading;
            HealthIcon.Tints[1].A = HealthFading;
            HealthDigits.Tints[0].A = HealthFading;
            HealthDigits.Tints[1].A = HealthFading;
            if ( !bCoolHudLeftAlign )
                DrawSpriteWidget(C, HealthIcon);
            DrawNumericWidget(C, HealthDigits, DigitsSmall);

            if ( ArmorDigits.Value > 0 ) {
                ArmorIcon.Tints[0].A = HealthFading;
                ArmorIcon.Tints[1].A = HealthFading;
                ArmorDigits.Tints[0].A = HealthFading;
                ArmorDigits.Tints[1].A = HealthFading;
                if ( !bCoolHudLeftAlign )
                    DrawSpriteWidget(C, ArmorIcon);
                DrawNumericWidget(C, ArmorDigits, DigitsSmall);
            }
            HealthDigits.OffsetX = 0;
            ArmorDigits.OffsetX = 0;
            HealthDigits.OffsetY = 0;
            ArmorDigits.OffsetY = 0;
        }
        if ( bDisplayQuickSyringe )
            DrawQuickSyringe(C);
    }
    else {
        // restore health alpha to default
        HealthIcon.Tints[0].A = KFHUDAlpha;
        HealthIcon.Tints[1].A = KFHUDAlpha;
        HealthDigits.Tints[0].A = KFHUDAlpha;
        HealthDigits.Tints[1].A = KFHUDAlpha;
        ArmorIcon.Tints[0].A = KFHUDAlpha;
        ArmorIcon.Tints[1].A = KFHUDAlpha;
        ArmorDigits.Tints[0].A = KFHUDAlpha;
        ArmorDigits.Tints[1].A = KFHUDAlpha;
        // classic hud
        DrawOldHudItems(C);
    }

    if ( bZedHealthShow )
        DrawZedHealth(C);
    else if ( ScrnPerk != none )
        ScrnPerk.Static.SpecialHUDInfo(KFPRI, C);

    if ( Level.TimeSeconds - LastVoiceGainTime < 0.333 )  {
        if ( !bUsingVOIP && PlayerOwner != None && PlayerOwner.ActiveRoom != None &&
             PlayerOwner.ActiveRoom.GetTitle() == "Team" )
        {
            bUsingVOIP = true;
            PlayerOwner.NotifySpeakingInTeamChannel();
        }
        DisplayVoiceGain(C);
    }
    else
        bUsingVOIP = false;

    if ( bDisplayInventory || bInventoryFadingOut )
        DrawInventory(C);

    if ( BlamedMonsterClass != none )
        DrawBlameIcons(C);
    if ( ShowDamages > 0 )
        DrawDamage(C);

    if ( bSpectatingScrn || bSpectatingZED )
        DrawFirstPersonSpectatorHUD(C);
    else {
        if ( ScrnPawnOwner != none ) {
            DrawCookingBar(C);
        }
    }
}

function DrawHudPassC(Canvas C)
{
    DrawFadeEffect(C);

    if ( bShowScoreBoard && ScoreBoard != None )
        ScoreBoard.DrawScoreboard(C);

    // portrait
    if ( bShowPortrait && (Portrait != None) )
        DrawPortraitSE(C); // finally this is not final :)  -- PooSH

    if( bCrosshairShow && bShowKFDebugXHair )
        DrawCrosshair(C);

    // Slow, for debugging only
    if( bDebugPlayerCollision && (class'ROEngine.ROLevelInfo'.static.RODebugMode() || Level.NetMode == NM_StandAlone) )
        DrawPointSphere();
}

function DrawQuickSyringe(Canvas C)
{
    local float t;
    local byte A;
    local Syringe S;

    t = Level.TimeSeconds - QuickSyringeStartTime; // time elapsed
    if ( t > QuickSyringeDisplayTime ) {
        bDisplayQuickSyringe = false;
        return;
    }

    S = Syringe(PawnOwner.FindInventoryType(class'Syringe'));
    if ( S == none ) {
        QuickSyringeDigits.Value = 0;
    }
    else
        QuickSyringeDigits.Value = S.ChargeBar() * 100;

    if ( QuickSyringeDigits.Value < 50 ) {
        QuickSyringeDigits.Tints[0].R = 128;
        QuickSyringeDigits.Tints[0].G = 128;
        QuickSyringeDigits.Tints[0].B = 128;
    }
    else if ( QuickSyringeDigits.Value < 100 ) {
        QuickSyringeDigits.Tints[0].R = 192;
        QuickSyringeDigits.Tints[0].G = 96;
        QuickSyringeDigits.Tints[0].B = 96;
    }
    else {
        QuickSyringeDigits.Tints[0] = TeamColors[TeamIndex];
    }
    QuickSyringeDigits.Tints[1] = QuickSyringeDigits.Tints[0];


    if ( bCoolHudActive && !bCoolHudLeftAlign ) {
        QuickSyringeIcon.PosX = WeightIcon.PosX;
        QuickSyringeDigits.PosX = WeightDigits.PosX;
    }
    else {
        QuickSyringeIcon.PosX = default.QuickSyringeIcon.PosX;
        QuickSyringeDigits.PosX = default.QuickSyringeDigits.PosX;
    }

    A = KFHUDAlpha;
    if ( t < QuickSyringeFadeInTime )
        A = 255 * t / QuickSyringeFadeInTime;
    else {
        t = QuickSyringeDisplayTime - t; // time remaining
        if ( t < QuickSyringeFadeOutTime )
            A = 255 * t / QuickSyringeFadeOutTime;
    }
    A = min(A, KFHUDAlpha);
    QuickSyringeBG.Tints[0].A = A;
    QuickSyringeBG.Tints[1].A = A;
    QuickSyringeIcon.Tints[0].A = A;
    QuickSyringeIcon.Tints[1].A = A;
    QuickSyringeDigits.Tints[0].A = A;
    QuickSyringeDigits.Tints[1].A = A;

    if ( !bLightHud && !bCoolHudActive )
        DrawSpriteWidget(C, QuickSyringeBG);
    DrawSpriteWidget(C, QuickSyringeIcon);
    DrawNumericWidget(C, QuickSyringeDigits, DigitsSmall);
}

function IntBox GetSpriteWidgetCoords(Canvas C, out SpriteWidget w)
{
    local IntBox box;
    local float scale;

    // XXX: should we apply w.Scale too?
    scale = w.TextureScale * HudCanvasScale * HudScale;

    // left
    box.X1 = C.ClipX * w.PosX;
    // width
    box.X2 = w.TextureCoords.X2 * ResScaleX * scale;
    // top
    box.Y1 = C.ClipY * w.PosY;
    // height
    box.Y2 = w.TextureCoords.Y2 * ResScaleY * scale;
    return box;
}

function DrawOldHudItems(Canvas C)
{
    local byte Counter, TempLevel;
    local float TempX, TempY, TempSize, BonusPerkX;
    local Material TempMaterial, TempStarMaterial;
    local IntBox box;

    // if ( bShowSpeed ) {
    //     C.Font = LoadSmallFontStatic(SpeedometerFont);
    //     C.SetPos(C.ClipX * SpeedometerX, C.ClipY * SpeedometerY);
    //     C.DrawText(GetSpeedStr(C) $ " ups");
    // }

    // HEALTH
    if ( !bLightHud && !bSpectatingZED )
        DrawSpriteWidget(C, HealthBG);
    DrawSpriteWidget(C, HealthIcon);
    DrawNumericWidget(C, HealthDigits, DigitsSmall);

    if ( bSpectatingZED )
        return;

    // ARMOR
    if ( !bLightHud )
        DrawSpriteWidget(C, ArmorBG);
    if ( !bLightHud || ArmorDigits.Value > 0 ) {
        DrawSpriteWidget(C, ArmorIcon);
        DrawNumericWidget(C, ArmorDigits, DigitsSmall);
    }

    // when scoreboard visible, draw max weight/speed values instead of the current ones
    if (bShowScoreboard) {
        C.Font = GetFontSizeIndex(C, -1);
        C.DrawColor = WeightDigits.Tints[0];
        C.TextSize(strMax, TempX, TempY);

        if (!bSpectating) {
            box = GetSpriteWidgetCoords(C, WeightBG);
            C.SetPos(box.X1 + (box.X2 - TempX)/2, box.Y1 - TempY);
            C.DrawText(strMax);
        }
        if (bShowSpeed) {
            box = GetSpriteWidgetCoords(C, SpeedBG);
            C.SetPos(box.X1 + (box.X2 - TempX)/2, box.Y1 - TempY);
            C.DrawText(strMax);
        }
    }

    // WEIGHT
    if ( ScrnPawnOwner != none ) {
        if ( !bLightHud )
            DrawSpriteWidget(C, WeightBG);
        DrawSpriteWidget(C, WeightIcon);
        DrawNumericWidget(C, WeightDigits, DigitsSmall);
    }

    if (bShowSpeed) {
        if (!bLightHud)
            DrawSpriteWidget(C, SpeedBG);
        DrawSpriteWidget(C, SpeedIcon);
        DrawNumericWidget(C, SpeedDigits, DigitsSmall);
    }

    // NADES
    if ( !bLightHud )
        DrawSpriteWidget(C, GrenadeBG);
    DrawSpriteWidget(C, GrenadeIcon);
    DrawNumericWidget(C, GrenadeDigits, DigitsSmall);

    if ( bDisplayQuickSyringe && !ClassIsChildOf(OwnerWeaponClass, class'Syringe') )
        DrawQuickSyringe(C);

    if ( OwnerWeaponClass != none ) {
        if ( KFMedicGun(OwnerWeapon) != none ) {
            MedicGunDigits.Value = KFMedicGun(OwnerWeapon).ChargeBar() * 100.0;
            if ( MedicGunDigits.Value * 5 < OwnerWeapon.FireModeClass[1].default.AmmoPerFire ) {
                MedicGunDigits.Tints[0] = LowAmmoColor;
            }
            else {
                MedicGunDigits.Tints[0] = TeamColors[TeamIndex];
            }
            MedicGunDigits.Tints[1] = MedicGunDigits.Tints[0];
            if ( !bLightHud )
                DrawSpriteWidget(C, MedicGunBG);
            DrawSpriteWidget(C, MedicGunIcon);
            DrawNumericWidget(C, MedicGunDigits, DigitsSmall);
        }

        if ( ClassIsChildOf(OwnerWeaponClass, class'Syringe') ) {
            if ( !bLightHud )
                DrawSpriteWidget(C, SyringeBG);
            DrawSpriteWidget(C, SyringeIcon);
            DrawNumericWidget(C, SyringeDigits, DigitsSmall);
        }
        else if ( ClassIsChildOf(OwnerWeaponClass, class'Welder') ) {
            if ( !bLightHud )
                DrawSpriteWidget(C, WelderBG);
            DrawSpriteWidget(C, WelderIcon);
            DrawNumericWidget(C, WelderDigits, DigitsSmall);
        }
        else if ( !OwnerWeaponClass.default.bMeleeWeapon && OwnerWeaponClass.default.bConsumesPhysicalAmmo ) {
            if ( !bLightHud )
                DrawSpriteWidget(C, ClipsBG);

            DrawNumericWidget(C, ClipsDigits, DigitsSmall);

            if ( ClassIsChildOf(OwnerWeaponClass, class'LAW') )
                DrawSpriteWidget(C, LawRocketIcon);
            else if ( ClassIsChildOf(OwnerWeaponClass, class'Crossbow') )
                DrawSpriteWidget(C, ArrowheadIcon);
            else if ( ClassIsChildOf(OwnerWeaponClass, class'CrossBuzzSaw') )
                DrawSpriteWidget(C, SawAmmoIcon);
            else if ( ClassIsChildOf(OwnerWeaponClass, class'PipeBombExplosive') )
                DrawSpriteWidget(C, PipeBombIcon);
            else if ( ClassIsChildOf(OwnerWeaponClass, class'M79GrenadeLauncher') )
                DrawSpriteWidget(C, M79Icon);
            else if ( OwnerWeaponClass == class'HuskGun' ) // ScrnHuskGun handled differently
                DrawSpriteWidget(C, HuskAmmoIcon);
            else if ( ClassIsChildOf(OwnerWeaponClass, class'M99SniperRifle') )
                DrawSpriteWidget(C, SingleBulletIcon);
            else {
                // Ammo in magazine
                if ( !bLightHud )
                    DrawSpriteWidget(C, BulletsInClipBG);
                DrawNumericWidget(C, BulletsInClipDigits, DigitsSmall);

                if ( ClassIsChildOf(OwnerWeaponClass, class'Flamethrower')
                        || ClassIsChildOf(OwnerWeaponClass, class'ScrnChainsaw') )
                {
                    DrawSpriteWidget(C, FlameIcon);
                    DrawSpriteWidget(C, FlameTankIcon);
                }
                else if ( ClassIsChildOf(OwnerWeaponClass, class'Shotgun')
                        || ClassIsChildOf(OwnerWeaponClass, class'BoomStick')
                        || ClassIsChildOf(OwnerWeaponClass, class'Winchester')
                        || ClassIsChildOf(OwnerWeaponClass, class'BenelliShotgun') )
                {
                    DrawSpriteWidget(C, SingleBulletIcon);
                    DrawSpriteWidget(C, BulletsInClipIcon);
                }
                else if ( ClassIsChildOf(OwnerWeaponClass, class'ZEDGun')
                        || ClassIsChildOf(OwnerWeaponClass, class'ZEDMKIIWeapon') )
                {
                    DrawSpriteWidget(C, ClipsIcon);
                    DrawSpriteWidget(C, ZedAmmoIcon);
                }
                else if ( ClassIsChildOf(OwnerWeaponClass, class'SealSquealHarpoonBomber')
                        || ClassIsChildOf(OwnerWeaponClass, class'SeekerSixRocketLauncher') )
                {
                    DrawSpriteWidget(C, ClipsIcon);
                    DrawSpriteWidget(C, SingleNadeIcon);
                }
                else if ( ClassIsChildOf(OwnerWeaponClass, class'M32GrenadeLauncher') ) {
                    DrawSpriteWidget(C, M79Icon);
                    DrawSpriteWidget(C, SingleNadeIcon);
                }
                else if ( ClassIsChildOf(OwnerWeaponClass, class'ScrnHuskGun') ) {
                    DrawSpriteWidget(C, HuskAmmoIcon);
                    DrawSpriteWidget(C, ZedAmmoIcon);
                }
                else {
                    DrawSpriteWidget(C, ClipsIcon);
                    DrawSpriteWidget(C, BulletsInClipIcon);
                }
            }
        }

        // FLASHLIGHT
        if ( OwnerWeapon != none && OwnerWeapon.bTorchEnabled ) {
            if ( !bLightHud )
                DrawSpriteWidget(C, FlashlightBG);
            DrawNumericWidget(C, FlashlightDigits, DigitsSmall);

            if ( OwnerWeapon.FlashLight != none && OwnerWeapon.FlashLight.bHasLight )
                DrawSpriteWidget(C, FlashlightIcon);
            else
                DrawSpriteWidget(C, FlashlightOffIcon);
        }


        // SECONDARY AMMO or LEFT GUN of dual pistols
        if ( bHasLeftGun ) {
            if ( !bLightHud )
                DrawSpriteWidget(C, LeftGunAmmoBG);
            DrawNumericWidget(C, LeftGunAmmoDigits, DigitsSmall);
            DrawSpriteWidget(C, LeftGunAmmoIcon);
        }
        else if ( (OwnerWeapon != none && OwnerWeapon.bHasSecondaryAmmo) || (bSpectating && CurClipsSecondary > 0) ) {
            if ( !bLightHud )
                DrawSpriteWidget(C, SecondaryClipsBG);
            DrawNumericWidget(C, SecondaryClipsDigits, DigitsSmall);
            DrawSpriteWidget(C, SecondaryClipsIcon);
        }
    }

    // DOSH
    if ( KFGRI != none && KFGRI.bHUDShowCash ) {
        DrawSpriteWidget(C, CashIcon);
        DrawNumericWidget(C, CashDigits, DigitsBig);
    }

    // PERK - RELATED STUFF
    if ( ScrnPerk == none )
        return;

    // EXPERIENCE LEVEL
    TempSize = 36 * VeterancyMatScaleFactor * 1.4;
    TempX = C.ClipX * 0.007;
    TempY = C.ClipY * 0.93 - TempSize;
    C.DrawColor = WhiteColor;

    TempLevel = KFPRI.ClientVeteranSkillLevel;
    if (bShowScoreboard && ClientRep != none && (TempLevel+1)<ClientRep.MaximumLevel) {
        // Draw progress bar.
        bDisplayingProgress = true;
        if( NextLevelTimer<Level.TimeSeconds ) {
            NextLevelTimer = Level.TimeSeconds+3.f;
            LevelProgressBar = ScrnPerk.Static.GetTotalProgress(ClientRep,TempLevel+1);
        }
        ScrnScoreBoardClass.Static.DrawProgressBar(C,TempX,TempY-TempSize*0.12f,TempSize*2.f,TempSize*0.1f,VisualProgressBar);
    }

    C.DrawColor.A = KFHUDAlpha;
    TempLevel = ScrnPerk.Static.PreDrawPerk(C,TempLevel,TempMaterial,TempStarMaterial);
    C.SetPos(TempX, TempY);
    C.DrawTile(TempMaterial, TempSize, TempSize, 0, 0, TempMaterial.MaterialUSize(), TempMaterial.MaterialVSize());

    TempX += (TempSize - VetStarSize);
    TempY += (TempSize - (2.0 * VetStarSize));

    TempLevel = min(TempLevel, PerkStarsMax);
    while( TempLevel > 0 ) {
        C.SetPos(TempX, TempY-(Counter*VetStarSize*0.8f));
        C.DrawTile(TempStarMaterial, VetStarSize, VetStarSize, 0, 0, TempStarMaterial.MaterialUSize(), TempStarMaterial.MaterialVSize());

        if( ++Counter==5 ) {
            Counter = 0;
            TempX+=VetStarSize;
        }
        --TempLevel;
    }

    BonusPerkX = TempX + VetStarSize;
    TempX = BonusPerkX + (TempSize - VetStarSize);
    TempY = C.ClipY * 0.93 - TempSize;
    // Bonus level. Show only if it doesn't match XP level and it is not the default 6.
    TempLevel = ScrnPerk.static.GetClientVeteranSkillLevel(KFPRI);
    if (KFPRI != none && TempLevel != KFPRI.ClientVeteranSkillLevel
            && (bShowScoreboard || TempLevel != 6 || KFPRI.ClientVeteranSkillLevel < 6)) {
        Counter = 0;
        TempLevel = ScrnPerk.Static.PreDrawPerk(C,TempLevel,TempMaterial,TempStarMaterial);
        C.SetPos(BonusPerkX, TempY);
        C.DrawColor = WhiteAlphaColor;
        C.DrawTile(TempMaterial, TempSize, TempSize, 0, 0, TempMaterial.MaterialUSize(), TempMaterial.MaterialVSize());

        TempY += (TempSize - (2.0 * VetStarSize));

        TempLevel = min(TempLevel, PerkStarsMax);
        while( TempLevel > 0 ) {
            C.SetPos(TempX, TempY-(Counter*VetStarSize*0.8f));
            C.DrawTile(TempStarMaterial, VetStarSize, VetStarSize, 0, 0, TempStarMaterial.MaterialUSize(), TempStarMaterial.MaterialVSize());

            if( ++Counter==5 ) {
                Counter = 0;
                TempX+=VetStarSize;
            }
            -- TempLevel;
        }
    }
    // adjust console message location
    ConsoleMessagePosX = fmax((TempX + 2*VetStarSize) / C.ClipX, 0.105);
    ConsoleMessagePosY = default.ConsoleMessagePosY;
}

// allows child classes to shift Cool HUD, they need to draw something beneath it
function CalcCoolHudCoords(Canvas C, float BaseSize, out float XCenter, out float YBottom)
{
    if ( bCoolHudLeftAlign )
        XCenter = BaseSize * (0.6 + CoolIconToBarSize);
    else
        XCenter = C.ClipX / 2;
    YBottom = C.ClipY;
}

function DrawCoolHud(Canvas C)
{
    local float XL, YL, TempX, TempY, BaseSize, TempSize, Offset, Pct;
    local float XCenter, YBottom, StatusBarHeight, fZoom;
    local Material TempMaterial;
    local byte Counter, TempLevel;
    local String s;

    if ( KFPRI == none )
        return;

    // init
    fZoom = CoolHudScale * C.ClipY/1080; // scale by resolution/aspect ratio
    BaseSize = 64.f * fZoom;
    C.Font = GetFontSizeIndex(C, 2*fZoom-8);
    CalcCoolHudCoords(C, BaseSize, XCenter, YBottom);

    s = class'ScrnUnicode'.default.Dosh @ int(KFPRI.Score);
    C.TextSize(s, XL, StatusBarHeight);
    YBottom -= StatusBarHeight;

    // perk progress for myself
    if ( bDrawingBonusLevel && KFPRI.ClientVeteranSkillLevel != ScrnPerk.static.GetClientVeteranSkillLevel(KFPRI) )
    {
        C.DrawColor = C.MakeColor(255, 255, 125, CoolPerkAlpha);
        C.TextSize(strBonusLevel, XL, YL);
        C.SetPos(XCenter-XL/2, YBottom);
        C.DrawText(strBonusLevel);
    }
    else {
        TempLevel = KFPRI.ClientVeteranSkillLevel+1;
        if ( ClientRep != none && ScrnPerk != none && TempLevel < ClientRep.MaximumLevel ) {
            bDisplayingProgress = true;
            if( NextLevelTimer<Level.TimeSeconds ) {
                NextLevelTimer = Level.TimeSeconds+3.f;
                LevelProgressBar = ScrnPerk.Static.GetTotalProgress(ClientRep,TempLevel);
            }
            C.DrawColor = WhiteAlphaColor;
            if ( KFPRI.ClientVeteranSkillLevel != ScrnPerk.static.GetClientVeteranSkillLevel(KFPRI) )
                C.DrawColor.A = CoolPerkAlpha;
            ScrnScoreBoardClass.Static.DrawProgressBar(C, XCenter - BaseSize/2,YBottom, BaseSize , StatusBarHeight, VisualProgressBar);
        }

        // Draw dosh on the top of XP bar
        if ( KFGRI != none && KFGRI.bHUDShowCash ) {
            C.DrawColor = ScrnScoreBoardClass.default.DoshColor;
            C.TextSize(s, XL, YL);
            C.SetPos(XCenter-XL/2, YBottom);
            C.DrawText(s);
        }
    }
    if ( KFGRI != none && KFGRI.bHUDShowCash && (bShowPoints || !KFGRI.bWaveInProgress) ) {
        DrawSpriteWidget(C, CoolCashIcon);
        DrawNumericWidget(C, CoolCashDigits, DigitsSmall);
    }



    // CENTRAL INFO --------------------------------------------------------------------------------
    TempY = DrawCoolBar(C, ScrnPawnOwner, KFPRI, XCenter-BaseSize/2, YBottom - BaseSize, BaseSize);
    // ---------------------------------------------------------------------------------------------
    ConsoleMessagePosX = 0.005;
    // adjust console message location
    if ( bCoolHudLeftAlign )
        ConsoleMessagePosY = TempY/C.ClipY - 0.01;
    else
        ConsoleMessagePosY = default.ConsoleMessagePosY;


    TempSize = BaseSize * CoolIconToBarSize;
    TempX = XCenter - BaseSize * 0.55 - TempSize;
    TempY = YBottom - TempSize;
    C.DrawColor = WhiteAlphaColor;
    // Avatar
    if ( ScrnPRI != none ) {
        TempMaterial = ScrnPRI.GetSpecialIcon();
        if ( TempMaterial != none ) {
            C.SetPos(TempX, TempY);
            C.DrawTile(TempMaterial, TempSize, TempSize, 0, 0, TempMaterial.MaterialUSize(), TempMaterial.MaterialVSize());
        }
    }



    // Draw sleed in the middle below avatar
    if ( bShowSpeed ) {
        s = GetSpeedStr(C) $ " ups";
        C.TextSize(s, XL, YL);
        C.SetPos(TempX +  (TempSize-XL)/2, YBottom + StatusBarHeight - YL);
        C.DrawText(s);
    }


    // chat icon
    C.DrawColor = WhiteAlphaColor;
    TempX = XCenter + BaseSize * 0.55;
    if ( ScrnPawnOwner.bIsTyping ) {
        C.SetPos(TempX, TempY);
        C.DrawTile(ChatIcon, TempSize, TempSize, 0, 0, ChatIcon.MaterialUSize(), ChatIcon.MaterialVSize());
        TempX += TempSize;
    }
    else {
        TempMaterial = none;
        if ( OwnerWeapon != none ) {
            TempMaterial = OwnerWeapon.TraderInfoTexture;
            if ( TempMaterial != none ) {
                C.SetPos(TempX, TempY);
                C.DrawTile(TempMaterial, TempSize, TempSize, 0, 0, TempMaterial.MaterialUSize(), TempMaterial.MaterialVSize());
            }
            if ( !OwnerWeapon.bMeleeWeapon ) {
                Offset = TempSize * 0.05;
                YL = TempSize * 0.10;
                if ( OwnerWeapon.bHasSecondaryAmmo && MaxAmmoSecondary > 0 )
                    DrawBar(C, TempX + Offset, YBottom - 3.2*YL, TempSize - 2*Offset, YL,
                        CurClipsSecondary/MaxAmmoSecondary, C.MakeColor(128, 192, 255, KFHUDAlpha));
                else if ( KFMedicGun(OwnerWeapon) != none ) {
                    Pct = KFMedicGun(OwnerWeapon).ChargeBar();
                    if ( Pct * 500 >= OwnerWeapon.FireModeClass[1].default.AmmoPerFire )
                        C.DrawColor = C.MakeColor(206, 64, 64, KFHUDAlpha);
                    else
                        C.DrawColor = C.MakeColor(128, 128, 128, KFHUDAlpha);
                    DrawBar(C, TempX + Offset, YBottom - 3.2*YL, TempSize - 2*Offset, YL,
                        KFMedicGun(OwnerWeapon).ChargeBar(), C.DrawColor);
                }

                if ( MaxAmmoPrimary > 0 ) {
                    if ( Syringe(OwnerWeapon) != none ) {
                        if ( Syringe(OwnerWeapon).ChargeBar() < 0.5 )
                            C.DrawColor = C.MakeColor(128, 128, 128, KFHUDAlpha);
                        else
                            C.DrawColor = C.MakeColor(206, 64, 64, KFHUDAlpha);
                    }
                    else
                        C.DrawColor = C.MakeColor(160, 160, 160, KFHUDAlpha);

                    DrawBar(C, TempX + Offset, YBottom - 2.1*YL, TempSize - 2*Offset, YL,
                        CurAmmoPrimary/MaxAmmoPrimary, C.DrawColor);
                }
                if ( OwnerWeapon.MagCapacity > 1) {
                    if ( bLowAmmo )
                        C.DrawColor = C.MakeColor(255, 206, 92, KFHUDAlpha);
                    else
                        C.DrawColor = C.MakeColor(92, 192, 92, KFHUDAlpha);
                    DrawBar(C, TempX + Offset, YBottom - YL, TempSize - 2*Offset, YL,
                        float(CurMagAmmo)/OwnerWeapon.MagCapacity, C.DrawColor);
                }
            }
        }
        // weight
        C.DrawColor.R = 192;
        C.DrawColor.G = 192;
        C.DrawColor.B = 192;
        s = int(ScrnPawnOwner.CurrentWeight)$"/"$int(ScrnPawnOwner.MaxCarryWeight)$ " kg";
        C.TextSize(s, XL, YL);
        C.SetPos(TempX + (TempSize-XL)/2, YBottom + StatusBarHeight - YL);
        C.DrawText(s);

        // draw nades
        if ( PlayerGrenade != none ) {
            C.DrawColor = WhiteAlphaColor;
            TempLevel = GrenadeDigits.Value;
            TempX += TempSize;
            TempMaterial = PlayerGrenade.TraderInfoTexture;
            if ( TempLevel > 0 && TempMaterial != none ) {

                Counter = 1;
                Offset = 0;
                YL = TempSize * 0.20;
                TempY = YBottom - YL;
                while ( TempLevel > 0 ) {
                    C.SetPos(TempX, TempY);
                    C.DrawTile(TempMaterial, YL*2, YL, 0, 0, TempMaterial.MaterialUSize(), TempMaterial.MaterialVSize());
                    if ( Counter == 5 ) {
                        Counter = 1;
                        TempX += YL + Offset;
                        TempY = YBottom - YL;
                    }
                    else {
                        ++Counter;
                        TempY -= YL;
                        TempY -= Offset;
                    }
                    --TempLevel;
                }
            }
        } // nades
    }




    //  ammo counter
    if ( OwnerWeapon != none && !OwnerWeapon.bMeleeWeapon && OwnerWeapon.bConsumesPhysicalAmmo ) {
        TempX = CoolHudAmmoOffsetX * C.ClipX;
        TempY = CoolHudAmmoOffsetY * C.ClipY;
        C.FontScaleX = CoolHudAmmoScale * fZoom;
        C.FontScaleY = CoolHudAmmoScale * fZoom;
        C.DrawColor = CoolHudAmmoColor;
        C.DrawColor.A = KFHUDAlpha;

        // total ammo
        if ( WeaponMaxCharge > 0 )
            s = string(int(CurAmmoPrimary));
        else if ( OwnerWeapon.MagCapacity > 1 )
            s = string(int(CurAmmoPrimary - CurMagAmmo));
        else
            s = " ";
        C.Font = LoadWaitingFont(1);// 0 - big, 1 - smaller
        C.TextSize(s, XL, YL);
        C.SetPos(TempX - XL, TempY - YL); // align bottom right
        C.DrawText(s);
        TempX -= XL;
        TempY -= YL*0.5;

        // magazine ammo
        if ( WeaponMaxCharge > 0 )
            s = string(int(WeaponChargePct*WeaponMaxCharge));
        else if ( OwnerWeapon.MagCapacity > 1 )
            s = string(CurMagAmmo - CurLeftGunAmmo);
        else
            s = string(int(CurAmmoPrimary));
        C.Font = LoadWaitingFont(0);// 0 - big, 1 - smaller
        C.TextSize(s, XL, YL);
        C.SetPos(TempX - XL, TempY - YL);
        if ( bLowAmmo || (bHasLeftGun && bRightGunLowAmmo) || WeaponMaxCharge > 0 ) {
            C.DrawColor = BulletsInClipDigits.Tints[0];
        }
        C.DrawText(s);

        if (bHasLeftGun) {
            s = string(CurLeftGunAmmo);
            C.TextSize(s, XL, YL);
            C.SetPos(C.ClipX - TempX, TempY - YL);
            if ( bLeftGunLowAmmo ) {
                C.DrawColor = LeftGunAmmoDigits.Tints[0];
            }
            else {
                C.DrawColor = CoolHudAmmoColor;
                C.DrawColor.A = KFHUDAlpha;
            }
            C.DrawText(s);
        }
        else if ( (OwnerWeapon != none && OwnerWeapon.bHasSecondaryAmmo) || (bSpectating && CurClipsSecondary > 0) ) {
            s = string(int(CurClipsSecondary));
            C.TextSize(s, XL, YL);
            C.SetPos(C.ClipX - TempX, TempY - YL);
            if ( CurClipsSecondary == 0 ) {
                C.DrawColor = NoAmmoColor;
            }
            else {
                C.DrawColor = CoolHudAmmoColor;
            }
            C.DrawColor.A = KFHUDAlpha;
            C.DrawText(s);
        }

        // restore
        C.FontScaleX = 1.0;
        C.FontScaleY = 1.0;
    }

}

function DrawWeaponName(Canvas C)
{
    local string CurWeaponName;
    local float XL,YL;

    if ( PawnOwner == None || bCoolHudActive )
        return;

    if ( PawnOwner.Weapon != none )
        CurWeaponName = PawnOwner.Weapon.GetHumanReadableName();
    else if ( PlayerOwner.Pawn != PawnOwner && ScrnPawnOwner != none
            && ScrnPawnOwner.SpecWeapon != none )
        CurWeaponName = ScrnPawnOwner.SpecWeapon.default.ItemName;

    if ( CurWeaponName == "" )
        return;


    C.Font  = GetFontSizeIndex(C, -1);
    C.DrawColor = TeamColors[TeamIndex];
    C.Strlen(CurWeaponName, XL, YL);

    // Diet Hud needs to move the weapon name a little bit or it looks weird
    if ( !bLightHud )
        C.SetPos((C.ClipX * 0.983) - XL, C.ClipY * 0.90);
    else
        C.SetPos((C.ClipX * 0.97) - XL, C.ClipY * 0.915);

    C.DrawText(CurWeaponName);
}

function SetLowAmmoColor(out Color C, int ammo)
{
    if (bLowAmmoColorSwitch) {
        C = SwitchDigitColors[SwitchDigitColorIndex];
    }
    else if (ammo > 0) {
        C = LowAmmoColor;
    }
    else {
        C = NoAmmoColor;
    }
    C.A = PulseAlpha;
}

function PulseColorIf(out Color C, bool req)
{
    if (req) {
        C.A = PulseAlpha;
    }
    else {
        C.A = KFHUDAlpha;
    }
}

function BlinkColorIf(out Color C, bool req)
{
    if (req) {
        C.A = BlinkAlpha;
    }
    else {
        C.A = KFHUDAlpha;
    }
}

function SetAlphaColor(out Color C, Color NewColor)
{
    C = NewColor;
    C.A = KFHUDAlpha;
}

function SetAlphaColorRGB(out Color C, byte R, byte G, byte B)
{
    C.R = R;
    C.G = G;
    C.B = B;
    C.A = KFHUDAlpha;
}

function UpdateHud()
{
    TeamColors[0].A = KFHUDAlpha;
    TeamColors[1].A = KFHUDAlpha;
    TextColors[0].A = KFHUDAlpha;
    TextColors[1].A = KFHUDAlpha;

    if( PawnOwner == none ) {
        super.UpdateHud();
        return;
    }

    CalculateAmmo();

    if ( OldHealth != HealthDigits.Value || OldArmor != ArmorDigits.Value ) {
        OldHealth = HealthDigits.Value;
        OldArmor = ArmorDigits.Value;
        HealthFading = 255;
        bHealthFadeOut = CoolHealthFadeOutTime > 0;
    }

    if ( ScrnPawnOwner != none ) {
        FlashlightDigits.Value = 100.0 * ScrnPawnOwner.TorchBatteryLife / ScrnPawnOwner.default.TorchBatteryLife + 0.0001;

        if (bSpectating) {
            WeightDigits.Value = ScrnPC.SpecWeight;
        }
        else if (bShowScoreboard) {
            WeightDigits.Value = int(ScrnPawnOwner.MaxCarryWeight + 0.0001);
        }
        else {
            WeightDigits.Value = int(ScrnPawnOwner.CurrentWeight + 0.0001);
        }
    }

    //reset to default values
    ClipsDigits.Tints[0]                = TeamColors[TeamIndex];
    ClipsDigits.Tints[1]                = TeamColors[TeamIndex];
    BulletsInClipDigits.Tints[0]        = TeamColors[TeamIndex];
    BulletsInClipDigits.Tints[1]        = TeamColors[TeamIndex];
    SecondaryClipsDigits.Tints[0]       = TeamColors[TeamIndex];
    SecondaryClipsDigits.Tints[1]       = TeamColors[TeamIndex];
    SpeedDigits.Tints[0]                = TeamColors[TeamIndex];
    SpeedDigits.Tints[1]                = TeamColors[TeamIndex];
    LeftGunAmmoDigits.Tints[0]          = TeamColors[TeamIndex];
    LeftGunAmmoDigits.Tints[1]          = TeamColors[TeamIndex];

    if ( OwnerWeapon != none )  {
        if ( WeaponMaxCharge > 0 ) {
            BulletsInClipDigits.Value = WeaponChargePct * WeaponMaxCharge;
            BulletsInClipDigits.Tints[0].R = 206 * (1.0-WeaponChargePct);
            BulletsInClipDigits.Tints[0].G = 206 * WeaponChargePct;
            BulletsInClipDigits.Tints[0].B = 0;
            if (WeaponChargePct > 0.9999)
                BulletsInClipDigits.Tints[0].A = PulseAlpha;
            BulletsInClipDigits.Tints[1] = BulletsInClipDigits.Tints[0];
        }
        else
            BulletsInClipDigits.Value = CurMagAmmo - CurLeftGunAmmo;

        if ( bLowAmmo || (bHasLeftGun && bRightGunLowAmmo) ) {
            SetLowAmmoColor(BulletsInClipDigits.Tints[0], BulletsInClipDigits.Value);
            BulletsInClipDigits.Tints[1] = BulletsInClipDigits.Tints[0];
        }

        if ( PlayerGrenade == none )
            FindPlayerGrenade();
        if ( PlayerGrenade != none )
            GrenadeDigits.Value =  PlayerGrenade.AmmoAmount(0);
        else
            GrenadeDigits.Value = 0;
    }
    else if ( bSpectatingScrn ) {
        // spectating
        BulletsInClipDigits.Value = CurMagAmmo;
        GrenadeDigits.Value = ScrnPC.SpecNades;
    }

    ClipsDigits.Value = CurClipsPrimary;

    if (bShowSpeed) {
        if (bShowScoreboard) {
            SpeedDigits.Value = GetMaxSpeed();
        }
        else {
            SpeedDigits.Value = GetCurrentSpeed();
        }
    }

    if (bHasLeftGun) {
        LeftGunAmmoDigits.Value = CurLeftGunAmmo;
        if ( bLeftGunLowAmmo ) {
            SetLowAmmoColor(LeftGunAmmoDigits.Tints[0], LeftGunAmmoDigits.Value);
            LeftGunAmmoDigits.Tints[1] = LeftGunAmmoDigits.Tints[0];
        }
    }

    SecondaryClipsDigits.Value = CurClipsSecondary;
    if ( SecondaryClipsDigits.Value == 0 ) {
        SetLowAmmoColor(SecondaryClipsDigits.Tints[0], SecondaryClipsDigits.Value);
        SecondaryClipsDigits.Tints[1] = SecondaryClipsDigits.Tints[0];
    }

    if( Vehicle(PawnOwner)!=None ) {
        if( Vehicle(PawnOwner).Driver!=None )
            HealthDigits.Value = Vehicle(PawnOwner).Driver.Health;
        ArmorDigits.Value = PawnOwner.Health;
    }
    else {
        HealthDigits.Value = PawnOwner.Health;
        ArmorDigits.Value = PawnOwner.ShieldStrength;
    }

    // "Poison" the health meter
    if (VomitHudTimer > Level.TimeSeconds) {
        HealthDigits.Tints[0] = PoisonHealthColor;
    }
    else if (PawnOwner.Health < 50) {
        HealthDigits.Tints[0] =  SwitchDigitColors[SwitchDigitColorIndex];
    }
    else if (ScrnPawnOwner != none && ScrnPawnOwner.Health < int(ScrnPawnOwner.HealthMax)
            && ScrnPawnOwner.ClientHealthToGive +  ScrnPawnOwner.Health >= int(ScrnPawnOwner.HealthMax)) {
        HealthDigits.Tints[0] = FullHealingColor;
    }
    else {
        HealthDigits.Tints[0] = TeamColors[TeamIndex];
    }
    HealthDigits.Tints[1] = HealthDigits.Tints[0];

    CashDigits.Value = PawnOwnerPRI.Score;
    CoolCashDigits.Value = PawnOwnerPRI.Score;
    WelderDigits.Value = 100 * CurAmmoPrimary/MaxAmmoPrimary;
    SyringeDigits.Value = WelderDigits.Value;
    if ( SyringeDigits.Value < 50 ) {
        SyringeDigits.Tints[0]= ItemNotReadyColor;
    }
    else if ( SyringeDigits.Value < 100 ) {
        SyringeDigits.Tints[0]= ItemChargingColor;
    }
    else {
        SyringeDigits.Tints[0] = TeamColors[TeamIndex];
    }
    SyringeDigits.Tints[1] = SyringeDigits.Tints[0];

    // bypass ServerPerks and vanilla KF
    Super(HudBase).UpdateHud();
}

function CalculateLeftGunAmmo()
{
    if ( ScrnDualDeagle(OwnerWeapon) != none ) {
        bHasLeftGun = true;
        CurLeftGunAmmo = ScrnDualDeagle(OwnerWeapon).LeftGunAmmoRemaining;
    }
    else if ( ScrnDualMK23Pistol(OwnerWeapon) != none ) {
        // exact class check to avoid ScrnDualMK23Laser
        bHasLeftGun = true;
        CurLeftGunAmmo = ScrnDualMK23Pistol(OwnerWeapon).LeftGunAmmoRemaining;
    }
    else if ( ScrnDual44Magnum(OwnerWeapon) != none ) {
        bHasLeftGun = true;
        CurLeftGunAmmo = ScrnDual44Magnum(OwnerWeapon).LeftGunAmmoRemaining;
    }
    else if ( ScrnDualFlareRevolver(OwnerWeapon) != none ) {
        bHasLeftGun = true;
        CurLeftGunAmmo = ScrnDualFlareRevolver(OwnerWeapon).LeftGunAmmoRemaining;
    }
}

function CalculateAmmo()
{
    local int i;

    MaxAmmoPrimary = 1;
    CurAmmoPrimary = 0;
    MaxAmmoSecondary = 0;
    CurClipsSecondary = 0;
    CurClipsPrimary = 0;
    bLowAmmo = false;
    WeaponChargePct = 0;
    WeaponMaxCharge = 0;
    CurMagAmmo = 0;
    bHasLeftGun = false;
    CurLeftGunAmmo = 0;
    bLeftGunLowAmmo = false;
    bRightGunLowAmmo = false;

    if ( PawnOwner == None  )
        return;

    if ( OwnerWeapon != none ) {
        OwnerWeapon.GetAmmoCount(MaxAmmoPrimary,CurAmmoPrimary);
        CurMagAmmo = OwnerWeapon.MagAmmoRemaining;

        if( OwnerWeapon.bHoldToReload )
            CurClipsPrimary = max(CurAmmoPrimary-CurMagAmmo,0); // Single rounds reload, just show the true ammo count.
        else if ( OwnerWeapon.MagCapacity <= 1 )
            CurClipsPrimary = CurAmmoPrimary;
        else if ( CurAmmoPrimary <= 0 || CurAmmoPrimary <= CurMagAmmo )
            CurClipsPrimary = 0;
        else
            CurClipsPrimary = ceil((CurAmmoPrimary - CurMagAmmo) / OwnerWeapon.MagCapacity);

        if( OwnerWeapon.bHasSecondaryAmmo && OwnerWeapon.FireModeClass[1].default.AmmoClass != none ) {
            OwnerWeapon.GetSecondaryAmmoCount(MaxAmmoSecondary, CurClipsSecondary);
        }

        if ( ScrnHuskGun(OwnerWeapon) != none ) {
            WeaponChargePct = ScrnHuskGun(OwnerWeapon).ChargeAmount;
            WeaponMaxCharge = ScrnHuskGunFire(OwnerWeapon.GetFireMode(0)).MaxChargeAmmo;
        }
        else {
            if ( bShowLeftGunAmmo && Dualies(OwnerWeapon) != none ) {
                CalculateLeftGunAmmo();
            }

            if ( OwnerWeapon.MagCapacity > MinMagCapacity ) {
                i = max(OwnerWeapon.MagCapacity*LowAmmoPercent, 2);
                bLowAmmo = CurMagAmmo <= i;
                if (bHasLeftGun) {
                    i = max(i/2, 2);
                    bLeftGunLowAmmo = CurLeftGunAmmo <= i;
                    bRightGunLowAmmo = (CurMagAmmo-CurLeftGunAmmo) <= i;
                }
            }
        }
    }
    else if ( ScrnPawnOwner != none && PlayerOwner.Pawn != ScrnPawnOwner && ScrnPawnOwner.SpecWeapon != none ) {
        CurMagAmmo = ScrnPC.SpecMagAmmo;
        CurClipsPrimary = ScrnPC.SpecMags;
        CurClipsSecondary = ScrnPC.SpecSecAmmo;
        if ( ClassIsChildOf(ScrnPawnOwner.SpecWeapon, class'Welder') )
            MaxAmmoPrimary = 300; // lame, but this value is used by welder only
    }
}

function SetScoreBoardClass (class<Scoreboard> ScoreBoardClass)
{
    super.SetScoreBoardClass(ScoreBoardClass);

    if ( ScoreBoard != none )
        ScrnScoreBoardClass = class<ScrnScoreBoard>(ScoreBoard.class);
    if ( ScrnScoreBoardClass == none )
        ScrnScoreBoardClass = class'ScrnScoreBoard';
}

exec function TogglePlayerInfo()
{
    bHidePlayerInfo = !bHidePlayerInfo;
}

exec function SetBarStyle(byte value)
{
    if ( value >= BarStyles.length )
        return;

    BarStyle = value;
    if ( BarStyle < BARSTL_COOL ) {
        ScrnDrawPlayerInfoBase = ScrnDrawPlayerInfoClassic;
    }
    else {
        ScrnDrawPlayerInfoBase = ScrnDrawPlayerInfoNew;
    }
    if ( BarStyle == BARSTL_CLASSIC ) {
        PlayerInfoOffset = 1.0;
    }
}

exec function ToggleBarStyle()
{
    if ( BarStyle + 1 < BarStyles.length )
        SetBarStyle(BarStyle + 1);
    else {
        SetBarStyle(0);
    }
    SaveConfig();
}

exec function BarScale(float value)
{
    if ( value == 0.0 ) {
        PlayerOwner.ClientMessage("BarScale="$PlayerInfoScale);
        return;
    }
    PlayerInfoScale = value;
}

exec function BarOffset(float value)
{
    if ( value == 0.0 ) {
        PlayerOwner.ClientMessage("BarOffset="$PlayerInfoScale);
        return;
    }
    PlayerInfoOffset = value;
}

exec function SetHudStyle(byte value)
{
    if ( value >= HudStyles.length )
        return;

    HudStyle = value;
    bCoolHudLeftAlign = HudStyle == HUDSTL_COOL_LEFT;
    bCoolHud = bCoolHudLeftAlign || HudStyle == HUDSTL_COOL;
    class'ScrnVeterancyTypes'.default.bOldStyleIcons = HudStyle == HUDSTL_CLASSIC;
}

exec function ToggleHudStyle()
{
    if ( HudStyle + 1 < HudStyles.length )
        SetHudStyle(HudStyle + 1);
    else {
        SetHudStyle(0);
    }
    SaveConfig();
}

exec function CoolHudSize(float value)
{
    if ( value <= 0 ) {
        PlayerConsole.Message("Current Cool HUD Size = " $ CoolHudScale, 0);
        return;
    }
    CoolHudScale = fclamp(value, 1.5, 4.0);
    SaveConfig();
}

exec function CoolHudAmmoSize(float value)
{
    if ( value <= 0 ) {
        PlayerConsole.Message("Current Cool HUD Ammo Counter Size = " $ CoolHudAmmoScale, 0);
        return;
    }
    CoolHudAmmoScale = fclamp(value, 0.0, 4.0);
    SaveConfig();
}

exec function CoolHudAmmoX(float value)
{
    if ( value <= 0 ) {
        PlayerConsole.Message("Current Cool HUD Ammo Counter Position: X="$CoolHudAmmoOffsetX $ ". Y="$CoolHudAmmoOffsetY, 0);
        return;
    }
    CoolHudAmmoOffsetX = fclamp(value, 0.0, 1.0);
    SaveConfig();
}

exec function CoolHudAmmoY(float value)
{
    if ( value <= 0 ) {
        PlayerConsole.Message("Current Cool HUD Ammo Counter Position: X="$CoolHudAmmoOffsetX $ ". Y="$CoolHudAmmoOffsetY, 0);
        return;
    }
    CoolHudAmmoOffsetY = fclamp(value, 0.0, 1.0);
    SaveConfig();
}

function DrawPlayerInfo(Canvas C, Pawn P, float ScreenLocX, float ScreenLocY)
{
    local float Dist;
    local float OldZ, fZoom;
    local bool bSameTeam;
    local KFPlayerReplicationInfo EnemyPRI;
    local Color OriginalFullHealthColor;

    if ( bHidePlayerInfo )
        return;

    EnemyPRI = KFPlayerReplicationInfo(P.PlayerReplicationInfo);
    if ( P == none || EnemyPRI == none || KFPRI == none || KFPRI.bViewingMatineeCinematic )
        return;

    bSameTeam = KFPRI.Team == none || EnemyPRI.Team == none
        || KFPRI.Team.TeamIndex == EnemyPRI.Team.TeamIndex;
    HealthBarFullVisDist = default.HealthBarFullVisDist;
    if ( ScrnPerk != none )
        HealthBarFullVisDist *= ScrnPerk.static.GetHealPotency(KFPRI); // medic see HP bars better
    Dist = vsize(P.Location - PlayerOwner.CalcViewLocation);
    if ( Dist <= HealthBarFullVisDist )
        fZoom = 1.0;
    else {
        if ( !bSameTeam )
            return; // shorter distance on enemy team
        fZoom = 1.0 - (Dist - HealthBarFullVisDist) / (HealthBarCutoffDist - HealthBarFullVisDist);
        if ( fZoom < 0.01 )
            return; // too far away
    }
    if ( BarStyle >= BARSTL_MODERN ) {
        fZoom = 1.0 - 0.5*Dist/HealthBarCutoffDist;
        if ( ScrnPerk != none )
            fZoom *= fclamp(ScrnPerk.static.GetHealPotency(KFPRI), 1.0, 1.5); // larger HP bars for medic
        fZoom *= PlayerInfoScale;
    }
    else
        fZoom = 1.0;

    OldZ = C.Z;
    C.Z = 1;
    C.Style = ERenderStyle.STY_Alpha;

    // call the delegate function
    OriginalFullHealthColor = FullHealthColor;
    if (!bSameTeam) {
        // always display enemy health in red
        FullHealthColor = HealthBarColor;
    }
    ScrnDrawPlayerInfoBase(C, P, ScreenLocX, ScreenLocY, fZoom, EnemyPRI, bSameTeam);
    FullHealthColor = OriginalFullHealthColor;


    C.Z = OldZ;
    VetStarSize = default.VetStarSize; // restore from drawing in other places
}

delegate ScrnDrawPlayerInfoBase(Canvas C, Pawn P, float ScreenLocX, float ScreenLocY, float fZoom,
    KFPlayerReplicationInfo EnemyPRI, bool bSameTeam);


function ScrnDrawPlayerInfoClassic(Canvas C, Pawn P, float ScreenLocX, float ScreenLocY, float fZoom,
    KFPlayerReplicationInfo EnemyPRI, bool bSameTeam)
{
    local float XL, YL, TempX, TempY, TempSize;
    local float Offset;
    local byte BeaconAlpha,Counter;
    local Material TempMaterial, TempStarMaterial;
    local byte i, TempLevel;
    local ScrnHumanPawn EnemyScrnPawn;
    local ScrnCustomPRI EnemyScrnPRI;

    // zoom
    BeaconAlpha = clamp(255*fZoom, 50, KFHUDAlpha);
    BarLength = default.BarLength * fZoom;
    BarHeight = default.BarHeight * fZoom;
    HealthIconSize = default.HealthIconSize * fZoom;
    ArmorIconSize = HealthIconSize;
    TempSize = 36.f * VeterancyMatScaleFactor * fZoom;
    VetStarSize = default.VetStarSize * fZoom;
    Offset = (TempSize * 0.6) - (HealthIconSize + 2.0);


    // player name
    C.Font = GetFontSizeIndex(C, 4*fmin(fZoom,1.0)-8);
    if ( bSameTeam )
        C.SetDrawColor(255, 255, 255, BeaconAlpha);
    else {
        C.DrawColor = TextColors[EnemyPRI.Team.TeamIndex];
        C.DrawColor.A = BeaconAlpha;
    }
    ScrnScoreBoardClass.Static.TextSizeCountrySE(C,EnemyPRI,XL,YL);
    TempX = ScreenLocX - Offset - (0.5 * BarLength) - HealthIconSize - 2.0; // left pos of health icon
    ScrnScoreBoardClass.Static.DrawCountryNameSE(C, EnemyPRI, ScreenLocX - Offset - XL/2, ScreenLocY-(YL * 0.75), 0, !bSameTeam); // align center

    if ( bSameTeam || (ScrnPerk != none && ScrnPerk.static.ShowEnemyHealthBars(KFPRI, EnemyPRI)))
    {
        EnemyScrnPawn = ScrnHumanPawn(P);

        // Draw Tourney Icon only during trader time
        if ( BarStyle >= BARSTL_MODERN_EX || (KFGRI != none && !KFGRI.bWaveInProgress) ) {
            EnemyScrnPRI = class'ScrnCustomPRI'.static.FindMe(EnemyPRI);
            if ( EnemyScrnPRI != none && EnemyScrnPRI.GetSpecialIcon() != none ) {
                TempMaterial = EnemyScrnPRI.GetSpecialIcon();
                TempX -= TempSize + 2.0;
                TempY = ScreenLocY - YL*0.75 - TempSize; // just above the name
                C.SetPos(TempX, TempY);
                C.SetDrawColor(255,255,255,KFHUDAlpha);
                C.DrawTile(TempMaterial, TempSize, TempSize, 0, 0, TempMaterial.MaterialUSize(), TempMaterial.MaterialVSize());
            }
        }

        // perk
        if ( Class<SRVeterancyTypes>(EnemyPRI.ClientVeteranSkill)!=none
                && EnemyPRI.ClientVeteranSkill.default.OnHUDIcon!=none )
        {
            TempX = ScreenLocX + ((BarLength + HealthIconSize) * 0.5) - (TempSize * 0.25) - Offset;
            TempY = ScreenLocY - YL - (TempSize * 0.75);
            C.DrawColor.A = BeaconAlpha;
            TempLevel = Class<SRVeterancyTypes>(EnemyPRI.ClientVeteranSkill).Static.PreDrawPerk(C,
                        EnemyPRI.ClientVeteranSkillLevel,
                        TempMaterial,TempStarMaterial);
            C.SetPos(TempX, TempY);
            C.DrawTile(TempMaterial, TempSize, TempSize, 0, 0, TempMaterial.MaterialUSize(), TempMaterial.MaterialVSize());

            TempX += (TempSize - (VetStarSize * 0.75));
            TempY += (TempSize - (VetStarSize * 1.5));

            for ( i = 0; i < TempLevel; i++ )
            {
                C.SetPos(TempX, TempY-(Counter*VetStarSize*0.7f));
                C.DrawTile(TempStarMaterial, VetStarSize * 0.7, VetStarSize * 0.7, 0, 0, TempStarMaterial.MaterialUSize(), TempStarMaterial.MaterialVSize());

                if( ++Counter==5 )
                {
                    Counter = 0;
                    TempX+=VetStarSize;
                }
            }
        }

        // Health
        if ( P.Health > 0 ) {
            if ( EnemyScrnPawn != none && P.Health < P.HealthMax && EnemyScrnPawn.ClientHealthToGive > 0 ) {
                DrawKFBarEx(C, ScreenLocX - Offset, (ScreenLocY - YL) - 0.4 * BarHeight, FClamp(P.Health / P.HealthMax, 0, 1), BeaconAlpha, false,
                    FClamp(float(EnemyScrnPawn.ClientHealthToGive) / P.HealthMax, 0, 1.0 - P.Health / P.HealthMax));
            }
            else
                DrawKFBarEx(C, ScreenLocX - Offset, (ScreenLocY - YL) - 0.4 * BarHeight, FClamp(P.Health / P.HealthMax, 0, 2), BeaconAlpha, false);
        }
        // Armor
        if ( P.ShieldStrength > 0 )
            DrawKFBarEx(C, ScreenLocX - Offset, (ScreenLocY - YL) - 1.5 * BarHeight, FClamp(P.ShieldStrength / 100.f, 0, 2), BeaconAlpha, true);
    }
    else
        TempX = ScreenLocX + ((BarLength + HealthIconSize) * 0.5) - (TempSize * 0.25) - Offset;


    TempX+=VetStarSize;
    TempY = ScreenLocY - YL - (TempSize * 0.75);
    C.SetDrawColor(255, 255, 255, BeaconAlpha);
    if ( P.bIsTyping ) {
        C.SetPos(TempX, TempY);
        C.DrawTile(ChatIcon, TempSize, TempSize, 0, 0, ChatIcon.MaterialUSize(), ChatIcon.MaterialVSize());
    }
    else if ( bSameTeam && EnemyScrnPawn != none && EnemyScrnPawn.SpecWeapon != none && BarStyle >= BARSTL_MODERN_EX ){
        // draw weapon icon and ammo status
        TempMaterial = EnemyScrnPawn.SpecWeapon.default.TraderInfoTexture;
        if ( TempMaterial != none ) {
            Offset = TempSize * 0.05;
            YL = TempSize * 0.15;
            C.SetPos(TempX, TempY);
            C.DrawTile(TempMaterial, TempSize, TempSize, 0, 0, TempMaterial.MaterialUSize(), TempMaterial.MaterialVSize());
            if (EnemyScrnPawn.AmmoStatus > 0 ) {
                // AmmoStatus=1 indicates that weapon is empty, but it consumes ammo
                DrawBar(C, TempX + Offset, ScreenLocY - YL - Offset, TempSize - 2*Offset, YL,
                    (EnemyScrnPawn.AmmoStatus-1)/254.0, C.MakeColor(160, 160, 160, BeaconAlpha));
            }
        }
    }
}


function ScrnDrawPlayerInfoNew(Canvas C, Pawn P, float ScreenLocX, float ScreenLocY, float fZoom,
    KFPlayerReplicationInfo EnemyPRI, bool bSameTeam)
{
    local float XL, YL, TempX, TempY, BaseSize, TempSize, Offset;
    local float BottomBarHeight;
    local byte BeaconAlpha;
    local Material TempMaterial;
    local ScrnHumanPawn EnemyScrnPawn;
    local ScrnCustomPRI EnemyScrnPRI;

    // init
    EnemyScrnPawn = ScrnHumanPawn(P);
    fZoom *= C.ClipY/1080; // scale by resolution/aspect ratio
    //BeaconAlpha = clamp(255*fZoom, 50, KFHUDAlpha);
    BeaconAlpha = 255;
    BaseSize = 64.f * fZoom;
    C.Font = GetFontSizeIndex(C, 4*fmin(fZoom,1.0)-8);
    C.TextSize("0", XL, BottomBarHeight);
    ScreenLocY -= BottomBarHeight;

    // player name
    if ( bSameTeam )
        C.SetDrawColor(255, 255, 255, BeaconAlpha);
    else {
        C.DrawColor = TextColors[EnemyPRI.Team.TeamIndex];
        C.DrawColor.A = BeaconAlpha;
    }
    ScrnScoreBoardClass.Static.TextSizeCountrySE(C,EnemyPRI,XL,YL);
    ScreenLocY -= YL;
    ScrnScoreBoardClass.Static.DrawCountryNameSE(C, EnemyPRI, ScreenLocX - XL/2, ScreenLocY, 0, !bSameTeam); // align center

    // CENTRAL INFO --------------------------------------------------------------------------------
    if ( bSameTeam || (ScrnPerk != none && ScrnPerk.static.ShowEnemyHealthBars(KFPRI, EnemyPRI)))
        DrawCoolBar(C, P, EnemyPRI, ScreenLocX - BaseSize/2, ScreenLocY - BaseSize, BaseSize);
    // ---------------------------------------------------------------------------------------------

    C.SetDrawColor(255,255,255,BeaconAlpha);
    TempSize = BaseSize * CoolIconToBarSize;
    TempX = ScreenLocX - BaseSize * 0.55 - TempSize;
    TempY = ScreenLocY - TempSize;
    C.SetDrawColor(255,255,255,BeaconAlpha);
    // Avatar
    EnemyScrnPRI = class'ScrnCustomPRI'.static.FindMe(EnemyPRI);
    if ( EnemyScrnPRI != none ) {
        TempMaterial = EnemyScrnPRI.GetSpecialIcon();
        if ( TempMaterial != none ) {
            C.SetPos(TempX, TempY);
            C.DrawTile(TempMaterial, TempSize, TempSize, 0, 0, TempMaterial.MaterialUSize(), TempMaterial.MaterialVSize());
        }
    }

    // chat icon
    TempX = ScreenLocX + BaseSize * 0.55;
    if ( P.bIsTyping ) {
        C.SetPos(TempX, TempY);
        C.DrawTile(ChatIcon, TempSize, TempSize, 0, 0, ChatIcon.MaterialUSize(), ChatIcon.MaterialVSize());
    }
    else if ( bSameTeam && EnemyScrnPawn != none && EnemyScrnPawn.SpecWeapon != none ){
        // draw weapon icon and ammo status
        TempMaterial = EnemyScrnPawn.SpecWeapon.default.TraderInfoTexture;
        if ( TempMaterial != none ) {
            Offset = TempSize * 0.05;
            YL = TempSize * 0.15;
            C.SetPos(TempX, TempY);
            C.DrawTile(TempMaterial, TempSize, TempSize, 0, 0, TempMaterial.MaterialUSize(), TempMaterial.MaterialVSize());
            if (EnemyScrnPawn.AmmoStatus > 0 ) {
                // AmmoStatus=1 indicates that weapon is empty, but it consumes ammo
                DrawBar(C, TempX + Offset, ScreenLocY - YL - Offset, TempSize - 2*Offset, YL,
                    (EnemyScrnPawn.AmmoStatus-1)/254.0, C.MakeColor(160, 160, 160, BeaconAlpha));
            }
        }
    }
}


function float DrawCoolBar(Canvas C, Pawn P, KFPlayerReplicationInfo PawnPRI,
    float BaseX, float BaseY, float BaseSize)
{
    local float UpperBound;
    local float TempSize, TempX, TempY, XL, YL;
    local float Radius, Angle, Pct, Offset;
    local material TempMaterial,TempStarMaterial;
    local byte Counter, TempLevel, PerkLevel;
    local ScrnHumanPawn EnemyScrnPawn;
    local int shield;
    local class<ScrnVeterancyTypes> EnemyPerk;

    C.Style = ERenderStyle.STY_Alpha;
    PassStyle = STY_Alpha; // required for DrawNumericWidget()

    UpperBound = BaseY;
    EnemyScrnPawn = ScrnHumanPawn(P);
    if ( PawnPRI != none )
        EnemyPerk = Class<ScrnVeterancyTypes>(PawnPRI.ClientVeteranSkill);
    // perk
    if ( EnemyPerk!=none && EnemyPerk.default.OnHUDIcon!=none )
    {
        TempSize = BaseSize * CoolPerkToBarSize;
        TempX = BaseX + (BaseSize-TempSize)/2;
        TempY = BaseY + BaseSize*CoolPerkOffsetY;
        PerkLevel = EnemyPerk.static.GetClientVeteranSkillLevel(PawnPRI);
        if ( PerkLevel != PawnPRI.ClientVeteranSkillLevel ) {
            C.DrawColor.A = CoolPerkAlpha;
            if ( !bDrawingBonusLevel )
                PerkLevel = PawnPRI.ClientVeteranSkillLevel;
        }
        TempLevel = EnemyPerk.Static.PreDrawPerk(C, PerkLevel, TempMaterial,TempStarMaterial);
        C.SetPos(TempX, TempY);
        C.DrawTile(TempMaterial, TempSize, TempSize, 0, 0, TempMaterial.MaterialUSize(), TempMaterial.MaterialVSize());

        // draw stars in arc
        TempSize = BaseSize * CoolStarToBarSize;
        Radius = BaseSize/2 - TempSize;
        // center point
        TempX = BaseX + (BaseSize-TempSize)/2;
        TempY = BaseY + BaseSize*0.35 - TempSize/2;
        TempLevel = min(TempLevel, PerkStarsMax);
        while (TempLevel > 0) {
            if (Counter == 0 ) {
                Counter = 10;
                Angle = PI/2;
                Radius += TempSize;
                if ( TempLevel < 10 && (TempLevel&1) == 1) {
                    YL = Radius;
                    XL = 0;
                }
                else {
                    Angle -= CoolStarAngleRad/2;
                    YL = Radius * sin(Angle);
                    XL = Radius * cos(Angle);
                }
                UpperBound = fmin(UpperBound, TempY - Radius);
            }
            else if (XL > 0)
                XL = -XL;
            else {
                Angle -= CoolStarAngleRad;
                YL = Radius * sin(Angle);
                XL = Radius * cos(Angle);
            }
            C.SetPos(TempX+XL, TempY - YL);
            C.DrawTile(TempStarMaterial, TempSize, TempSize, 0, 0, TempStarMaterial.MaterialUSize(), TempStarMaterial.MaterialVSize());
            --Counter;
            --TempLevel;
        }
    }

    // Health
    TempSize = BaseSize/2; // size in screen units
    XL = CoolBarSize/2;   // size of texture
    if (P.Health >= P.HealthMax) {
        C.SetPos(BaseX, BaseY);
        C.DrawColor = FullHealthColor;
        C.DrawTile(CoolBarOverlay, TempSize, BaseSize, 0, 0, XL, CoolBarSize);

        if ( P.Health > P.HealthMax ) {
            // overcharge
            Pct = fmax(2.0 - P.Health/P.HealthMax, 0);
            Offset = CoolHealthBarTop + CoolHealthBarHeight*Pct;
            YL = Offset * BaseSize / CoolBarSize;
            C.SetPos(BaseX, BaseY + YL);
            C.DrawColor = OverchargeHealthColor;
            C.DrawTile(CoolBarOverlay, TempSize, BaseSize-YL, 0, Offset, XL, CoolBarSize - Offset);
        }
    }
    else {
       // healed by not restored yet
       if ( EnemyScrnPawn != none && EnemyScrnPawn.ClientHealthToGive > 0 ) {
            Pct = fmax(1.0 - (EnemyScrnPawn.Health+float(EnemyScrnPawn.ClientHealthToGive))/P.HealthMax,0);
            Offset = CoolHealthBarTop + CoolHealthBarHeight*Pct;
            YL = Offset * BaseSize / CoolBarSize;
            C.SetPos(BaseX, BaseY + YL);
            C.DrawColor = HealingBarColor;
            C.DrawTile(CoolBarOverlay, TempSize, BaseSize-YL, 0, Offset, XL, CoolBarSize - Offset);
        }

        // current health
        Pct = 1.0 - float(P.Health)/P.HealthMax;
        Offset = CoolHealthBarTop + CoolHealthBarHeight*Pct;
        YL = Offset * BaseSize / CoolBarSize;
        C.SetPos(BaseX, BaseY + YL);
        if ( P.Health < 50 || (P == PlayerOwner.Pawn && VomitHudTimer > Level.TimeSeconds) )
            C.DrawColor = LowHealthColor;
        else if ( EnemyScrnPawn != none && EnemyScrnPawn.Health + EnemyScrnPawn.ClientHealthToGive >=P.HealthMax )
            C.DrawColor = FullHealthColor;
        else
            C.DrawColor = HealthBarColor;
        C.DrawTile(CoolBarOverlay, TempSize, BaseSize-YL, 0, Offset, XL, CoolBarSize - Offset);
    }

    // armor
    shield = P.ShieldStrength;
    if ( shield > 0 ) {
        C.DrawColor = ArmorBarColor;
        if ( shield >= 100 ) {
            // full armor
            C.SetPos(BaseX+TempSize, BaseY);
            C.DrawTile(CoolBarOverlay, TempSize, BaseSize, XL, 0, XL, CoolBarSize);
            shield -= 100;
            C.DrawColor = BigArmorColor;
        }

        if ( shield > 0 ) {
            Pct = 1.0 - (shield / 100.0);
            Offset = CoolHealthBarTop + CoolHealthBarHeight*Pct;
            YL = Offset * BaseSize / CoolBarSize;
            C.SetPos(BaseX+TempSize, BaseY + YL);
            C.DrawTile(CoolBarOverlay, TempSize, BaseSize-YL, XL, Offset, XL, CoolBarSize - Offset);
        }
    }

    // bar base
    C.SetPos(BaseX, BaseY);
    if ( bCoolHudTeamColor && PawnPRI.Team != none && PawnPRI.Team.TeamIndex < 2 )
        C.DrawColor = TeamColors[PawnPRI.Team.TeamIndex];
    else
        C.DrawColor = CoolHudColor;
    C.DrawTile(CoolBarBase, BaseSize, BaseSize, 0, 0, CoolBarBase.MaterialUSize(), CoolBarBase.MaterialVSize());

    // perk text
    CoolPerkLevelDigits.TextureScale = BaseSize/512.0 * 1080.0/C.ClipY; // NumericWidget scales itself according to resolution
    CoolPerkLevelDigits.PosX = (BaseX + BaseSize/2) / C.ClipX;
    CoolPerkLevelDigits.PosY = (BaseY + BaseSize*CoolPerkLevelOffsetY) / C.ClipY;
    CoolPerkLevelDigits.Value = PerkLevel;
    CoolPerkLevelDigits.Tints[0] = PerkColor(PerkLevel);
    CoolPerkLevelDigits.Tints[1] = CoolPerkLevelDigits.Tints[0];
    DrawNumericWidget(C, CoolPerkLevelDigits, DigitsSmall);

    return UpperBound;
}



function DrawBar(Canvas C, float X, float Y, float W, float H, float Pct, Color BarColor,
    optional bool bNoBackground, optional bool bVertical, optional int Margin)
{
    if ( !bNoBackground ) {
        C.SetDrawColor(92, 92, 92, BarColor.A);
        C.SetPos(X, Y);
        C.DrawTileStretched(WhiteMaterial, W, H);
    }

    if ( Pct > 0 ) {
        if ( Pct > 1.0 )
            Pct = 1.0;
        if ( Margin < 0 )
            Margin = 0;
        else if ( Margin == 0 )
            Margin = 1;
        X += Margin;
        Y += Margin;
        W -= 2*Margin;
        H -= 2*Margin;
        if ( bVertical )
            H *= Pct;
        else
            W *= Pct;

        C.DrawColor = BarColor;
        C.SetPos(X, Y);
        C.DrawTileStretched(WhiteMaterial, W, H);
    }
}

function DrawKFBarEx(Canvas C, float XCentre, float YCentre, float BarPercentage, byte BarAlpha,
        optional bool bArmor, optional float BarPercentage2)
{
    local Color BarColor2;

    BarColor2 = HealingBarColor;

    C.SetDrawColor(92, 92, 92, BarAlpha);
    C.SetPos(XCentre - 0.5 * BarLength, YCentre - 0.5 * BarHeight);
    C.DrawTileStretched(WhiteMaterial, BarLength, BarHeight);

    if (bArmor) {
        C.SetDrawColor(255, 255, 255, BarAlpha);
        C.SetPos(XCentre - (0.5 * BarLength) - ArmorIconSize - 2.0, YCentre - (ArmorIconSize * 0.5));
        C.DrawTile(ArmorIcon.WidgetTexture, ArmorIconSize, ArmorIconSize, 0, 0, ArmorIcon.WidgetTexture.MaterialUSize(), ArmorIcon.WidgetTexture.MaterialVSize());

        C.SetDrawColor(0, 0, 255, BarAlpha);
        if ( BarPercentage > 1.0 ) {
            C.DrawColor = BigArmorColor;
            BarPercentage -= 1.0;
            BarPercentage2 = 1.0 - BarPercentage;
            BarColor2 = ArmorBarColor;
        }
        else {
            C.DrawColor = ArmorBarColor;
        }
    }
    else {
        C.SetDrawColor(255, 255, 255, BarAlpha);
        C.SetPos(XCentre - (0.5 * BarLength) - HealthIconSize - 2.0, YCentre - (HealthIconSize * 0.5));
        C.DrawTile(HealthIcon.WidgetTexture, HealthIconSize, HealthIconSize, 0, 0, HealthIcon.WidgetTexture.MaterialUSize(), HealthIcon.WidgetTexture.MaterialVSize());

        if (BarStyle < BARSTL_MODERN || BarPercentage + BarPercentage2 < 1.0) {
            C.DrawColor = HealthBarColor;
        }
        else if (BarPercentage < 1.01) {
            C.DrawColor = FullHealthColor;
        }
        else {
            C.DrawColor = OverchargeHealthColor;
            BarPercentage -= 1.0;
            BarPercentage2 = 1.0 - BarPercentage;
            BarColor2 = FullHealthColor;
        }
    }

    BarPercentage = fclamp(BarPercentage, 0.0, 1.0);
    BarPercentage2 = fmin(BarPercentage2, 1.0 - BarPercentage);

    C.DrawColor.A = BarAlpha;
    C.SetPos(XCentre - (0.5 * BarLength) + 1.0, YCentre - (0.5 * BarHeight) + 1.0);
    C.DrawTileStretched(WhiteMaterial, (BarLength - 2.0) * BarPercentage, BarHeight - 2.0);

    if ( BarPercentage2 > 0 ) {
        C.DrawColor = BarColor2;
        C.DrawColor.A = BarAlpha;
        C.SetPos(XCentre - (0.5 * BarLength) + 1.0 + (BarLength - 2.0) * BarPercentage, YCentre - (0.5 * BarHeight) + 1.0);
        C.DrawTileStretched(WhiteMaterial, (BarLength - 2.0) * BarPercentage2, BarHeight - 2.0);
    }
}

function DrawBlamedIcon(Canvas C, float XCentre, float YBottom, byte BarAlpha)
{
    C.SetDrawColor(255, 255, 255, BarAlpha);
    C.SetPos(XCentre - (0.5 * BlamedIconSize), YBottom - BlamedIconSize);
    C.DrawTile(BlamedIcon.WidgetTexture, BlamedIconSize, BlamedIconSize, 0, 0, BlamedIcon.WidgetTexture.MaterialUSize(), BlamedIcon.WidgetTexture.MaterialVSize());
}

function ShowDamage(int Damage, float HitTime, vector HitLocation, byte DamTypeNum)
{
    local color c;

    DamagePopups[NextDamagePopupIndex].damage = Damage;
    DamagePopups[NextDamagePopupIndex].HitTime = HitTime;
    DamagePopups[NextDamagePopupIndex].DamTypeNum = DamTypeNum;
    DamagePopups[NextDamagePopupIndex].HitLocation = HitLocation;
    //ser random speed of fading out, so multiple damages in the same hit location don't overlap each other
    DamagePopups[NextDamagePopupIndex].RandX = 2.0 * frand();
    DamagePopups[NextDamagePopupIndex].RandY = 1.0 + frand();

    c.A = 255;
    if ( DamTypeNum == 1 ) { // headshots
        c = DamColorHeadshot;
    }
    else if ( DamTypeNum == 2 ) { // fire DoT
        c = DamColorFire;
    }
    else if ( DamTypeNum == 10 ) { // player-to-player damage
        c = DamColorPlayer;
    }
    else if ( Damage >= 500 ) {
        c = DamColorHigh;
    }
    else if ( Damage >= 175 ) {
        c = DamColorMid;
    }
    else if ( Damage > 0 ) {
        c = DamColorLow;
    }
    else {
        c = DamColorZero;
    }
    C.A = KFHUDAlpha;
    DamagePopups[NextDamagePopupIndex].FontColor = c;

    if( ++NextDamagePopupIndex >= DAMAGEPOPUP_COUNT)
        NextDamagePopupIndex=0;
}

function DrawDamage(Canvas C)
{
    local int i;
    local float TimeSinceHit;
    local vector CameraLocation, CamDir;
    local rotator CameraRotation;
    local vector HBScreenPos;
    local float TextWidth, TextHeight, x;

    C.GetCameraLocation(CameraLocation, CameraRotation);
    CamDir = vector(CameraRotation);
    C.Font = LoadFont(DamagePopupFont);
    for( i=0; i < DAMAGEPOPUP_COUNT ; i++ ) {
        TimeSinceHit = Level.TimeSeconds - DamagePopups[i].HitTime;
        if( TimeSinceHit > DamagePopupFadeOutTime
                || ( Normal(DamagePopups[i].HitLocation - CameraLocation) dot Normal(CamDir) < 0.1 ) ) //don't draw if player faced back to the hit location
            continue;

        HBScreenPos = C.WorldToScreen(DamagePopups[i].HitLocation);
        C.StrLen(DamagePopups[i].damage, TextWidth, TextHeight);
        //draw just on the hit location
        HBScreenPos.Y -= TextHeight/2;
        HBScreenPos.X -= TextWidth/2;

        //let numbers to fly up
        HBScreenPos.Y -= TimeSinceHit * TextHeight * DamagePopups[i].RandY;
        x = Sin(2*Pi * TimeSinceHit/DamagePopupFadeOutTime) * TextWidth * DamagePopups[i].RandX;
        // odd numbers start to flying to the right side, even - left
        // So in situations of decapitaion player could see both damages
        if ((i & 1) == 0)
            x *= -1.0;
        HBScreenPos.X += x;

        C.DrawColor = DamagePopups[i].FontColor;
        C.DrawColor.A = 255 * cos(0.5*Pi * TimeSinceHit/DamagePopupFadeOutTime);

        C.SetPos( HBScreenPos.X, HBScreenPos.Y);
        C.DrawText(DamagePopups[i].damage);
    }
}

exec function SetDamageFont(int inc) {
    DamageFontAdjust = inc;
    ResSizeX = 0;  // trigger ResolutionChanged() on the next render
    SaveConfig();
}

function MyPerkChanged(class<KFVeterancyTypes> OldPerk)
{
    // destroy current PerkOverlay, unless new perk has the same one
    if ( PerkOverlay != none && (ScrnPerk == none || ScrnPerk.default.HUDOverlay != PerkOverlay.class) ) {
        PerkOverlay.Destroy();
        PerkOverlay = none;
    }

    if ( PerkOverlay == none && ScrnPerk != none && ScrnPerk.default.HUDOverlay != none ) {
        PerkOverlay = spawn(ScrnPerk.default.HUDOverlay, self);
        if ( PerkOverlay != none )
            AddHudOverlay(PerkOverlay);
    }
}

function LinkActors()
{
    super.LinkActors();

    ScrnGRI = ScrnGameReplicationInfo(PlayerOwner.GameReplicationInfo);

    if (PlayerOwner != ScrnPC) {
        ScrnPC = ScrnPlayerController(PlayerOwner);
    }

    if (PawnOwner != none) {
        if (PawnOwner != ScrnPawnOwner) {
            ScrnPawnOwner = ScrnHumanPawn(PawnOwner);
            OwnerWeapon = none;
            KFPRI = none;
            ScrnPRI = none;
        }
        if (PawnOwner.Weapon != OwnerWeapon) {
            OwnerWeapon = KFWeapon(PawnOwner.Weapon);
        }
        // update KFPRI for spectators too
        if ( KFPRI != PawnOwner.PlayerReplicationInfo ) {
            KFPRI = KFPlayerReplicationInfo(PawnOwner.PlayerReplicationInfo);
            ScrnPRI = none; // it will be set later in this code
        }
    }
    else {
        ScrnPawnOwner = none;
        OwnerWeapon = none;
        if ( PlayerOwner != none ) {
            if ( KFPRI != PlayerOwner.PlayerReplicationInfo ) {
                KFPRI = KFPlayerReplicationInfo(PlayerOwner.PlayerReplicationInfo);
                ScrnPRI = none; // it will be set later in this code
            }
        }
        else {
            // wtf?
            KFPRI = none;
            ScrnPRI = none;
        }
    }

    // prevent square portrait of standard characters
    bSpecialPortrait = bSpecialPortrait && PortraitPRI != None
        && (PortraitPRI.PlayerID == LastPlayerIDTalking || LastPlayerIDTalking == 0);

    bSpectating = PawnOwner == none || PlayerOwner.Pawn != PawnOwner;
    bSpectatingScrn = bSpectating && ScrnPawnOwner != none;
    bSpectatingZED = bSpectating && !bSpectatingScrn && PawnOwner != none && KFMonster(PawnOwner) != none;

    bCoolHudActive = bCoolHud && !bShowScoreBoard && !bSpectating && ScrnPawnOwner != none;

    if ( OwnerWeapon != none )
        OwnerWeaponClass = OwnerWeapon.Class;
    else if ( bSpectatingScrn )
        OwnerWeaponClass = ScrnPawnOwner.SpecWeapon;

    if ( KFPRI != none ) {
        if ( ScrnPRI == none )
            ScrnPRI = class'ScrnCustomPRI'.static.FindMe(KFPRI);

        if ( PawnOwner != none ) {
            if ( PrevPerk != KFPRI.ClientVeteranSkill ) {
                ScrnPerk = class<ScrnVeterancyTypes>(KFPRI.ClientVeteranSkill);
                MyPerkChanged(PrevPerk);
                PrevPerk = KFPRI.ClientVeteranSkill;
            }
        }
    }
    else {
        ScrnPRI = none;
        ScrnPerk = none;
        if ( PrevPerk != none ) {
            MyPerkChanged(PrevPerk);
            PrevPerk = none;
        }
    }

    if (ScrnGRI != none) {
        if (WaveEndRule != ScrnGRI.WaveEndRule) {
            WaveRuleChanged(WaveEndRule, ScrnGRI.WaveEndRule);
            WaveEndRule = ScrnGRI.WaveEndRule;
        }
    }
}

event PostRender(Canvas C)
{
    if (C.SizeX != ResSizeX || C.SizeY != ResSizeY) {
        LinkActors();
        ResolutionChanged(C);
        ResSizeX = C.SizeX;
        ResSizeY = C.SizeY;
    }

    // Take the snapshot of the end game results as soon as the game is ended.
    // Do that even bHideHud=True - in case the user will change it later.
    if (KFGRI != none && KFGRI.EndGameType > 0 && !bScoreboardSnapshotTaken
            && ScrnScoreBoard(ScoreBoard) != none) {
        ScrnScoreBoard(ScoreBoard).Freeze(C);
        bScoreboardSnapshotTaken = true;
    }

    super.PostRender(C);
}

function ResolutionChanged(Canvas C)
{
    local int i;

    ObjFontSize = ResolveFontResolution(C, 1);
    C.Font = LoadFont(ObjFontSize);
    C.FontScaleX = 1.0;
    C.FontScaleY = 1.0;
    C.StrLen("MAXIMUM OBJECTIVE WIDTH   [100/200]", ObjWidth, ObjHeight);
    ObjWidth += 4.0;
    ObjHeight *= 1.5;
    ObjLeft = C.SizeX - ObjWidth - 2;
    ObjTop = 16.0 + 128.0 * fmin(1.0, C.SizeX / 1024.0);  // Wave Circle

    if ( C.ClipX <= 800 )
        i = 7;
    else if ( C.ClipX <= 1024 )
        i = 6;
    else if ( C.ClipX < 1400 )
        i = 5;
    else if ( C.ClipX < 1700 )
        i = 4;
    else
        i = 3;
    i -= DamageFontAdjust;
    DamagePopupFont = clamp(i, 0, 8);
}

function WaveRuleChanged(byte OldRule, byte NewRule)
{
}

function Tick(float deltaTime)
{
    super.Tick(deltaTime);

    if ( BlamedMonsterClass != none ) {
        BlameCountdown -= deltaTime;
        if ( BlameCountdown <= 0 ) {
            BlamedMonsterClass = none;
            BlameCountdown = default.BlameCountdown; // set for the next blame
        }
    }

    if ( bHealthFadeOut ) {
        HealthFading -= deltaTime * 255.0 / CoolHealthFadeOutTime;
        if ( HealthFading <= 0 )
            bHealthFadeOut = false;
    }

    if ( PulseAlpha < 100 )
        PulseAlpha = 250;
    else
        PulseAlpha -= PulseRate * deltaTime / Level.TimeDilation;

    BlinkPhase -= BlinkRate * deltaTime / Level.TimeDilation;
    if (BlinkPhase < 0) {
        BlinkPhase = 512;
    }
    BlinkAlpha = clamp(BlinkPhase, 0, 255);

    if (Level.TimeSeconds > SwitchDigitColorTime) {
        SwitchDigitColorIndex = 1 - SwitchDigitColorIndex;
        SwitchDigitColorTime = Level.TimeSeconds + 0.2;
    }

    if ( bXPBonusFadingOut ) {
        CoolPerkAlpha -= XPBonusFadeRate * deltaTime;
        if ( CoolPerkAlpha <= 10) {
            CoolPerkAlpha = 10;
            bXPBonusFadingOut = false;
            bDrawingBonusLevel = !bDrawingBonusLevel;
            bXPBonusFadingIn = true;
        }
    }
    else if ( bXPBonusFadingIn ) {
        CoolPerkAlpha += XPBonusFadeRate * deltaTime;
        if ( CoolPerkAlpha >= 255 ) {
            CoolPerkAlpha = 255;
            bXPBonusFadingIn = false;
            if ( bDrawingBonusLevel )
                XPBonusNextPlaseTime = Level.TimeSeconds + BonusLevelShowTime;
            else
                XPBonusNextPlaseTime = Level.TimeSeconds + XPLevelShowTime;
        }
    }
    else if ( Level.TimeSeconds > XPBonusNextPlaseTime )
        bXPBonusFadingOut = true;
}


function DrawHealthBar(Canvas C, Actor A, int Health, int MaxHealth, float Height)
{
    local vector CameraLocation, CamDir, TargetLocation, HBScreenPos;
    local rotator CameraRotation;
    local float Dist, HealthPct;
    local color OldDrawColor;

    // rjp --  don't draw the health bar if menus are open
    // exception being, the Veterancy menu

    if ( PlayerOwner.Player.GUIController.bActive && GUIController(PlayerOwner.Player.GUIController).ActivePage.Name != 'GUIVeterancyBinder' )
    {
        return;
    }

    OldDrawColor = C.DrawColor;

    C.GetCameraLocation(CameraLocation, CameraRotation);
    if ( KFMonster(A) != none && KFMonster(A).bUseExtendedCollision )
        TargetLocation = A.Location + vect(0, 0, 1) * (KFMonster(A).ColHeight + KFMonster(A).ColOffset.Z);
    else
        TargetLocation = A.Location + vect(0, 0, 1) * A.CollisionHeight;
    Dist = VSize(TargetLocation - CameraLocation);

    EnemyHealthBarLength = FMin(default.EnemyHealthBarLength * (float(C.SizeX) / 1024.f),default.EnemyHealthBarLength);
    EnemyHealthBarHeight = FMin(default.EnemyHealthBarHeight * (float(C.SizeX) / 1024.f),default.EnemyHealthBarHeight);


    CamDir  = vector(CameraRotation);

    // Check Distance Threshold / behind camera cut off
    if ( Dist > HealthBarCutoffDist || (Normal(TargetLocation - CameraLocation) dot CamDir) < 0 )
    {
        return;
    }

    HBScreenPos = C.WorldToScreen(TargetLocation);

    // Target is located behind camera
    if ( HBScreenPos.X <= 0 || HBScreenPos.X >= C.SizeX || HBScreenPos.Y <= 0 || HBScreenPos.Y >= C.SizeY)
    {
        return;
    }

    if ( FastTrace(TargetLocation, CameraLocation) )
    {
        C.SetDrawColor(192, 192, 192, 255);
        C.SetPos(HBScreenPos.X - EnemyHealthBarLength * 0.5, HBScreenPos.Y - EnemyHealthBarHeight);
        C.DrawTileStretched(WhiteMaterial, EnemyHealthBarLength, EnemyHealthBarHeight);

        HealthPct = 1.0f * Health / MaxHealth;

        if (KFMonster(A) != none) {
            C.SetDrawColor(255, 0, 0, 255);
        }
        else {
            C.SetDrawColor(0, 100, 200, 255);
        }
        C.SetPos(HBScreenPos.X - EnemyHealthBarLength * 0.5 + 1.0, HBScreenPos.Y - EnemyHealthBarHeight + 1.0);
        C.DrawTileStretched(WhiteMaterial, (EnemyHealthBarLength - 2.0) * HealthPct, EnemyHealthBarHeight - 2.0);
    }

    C.DrawColor = OldDrawColor;
}


function DrawBlameIcons(Canvas C)
{
    local KFMonster M;
    local vector CameraLocation, CamDir, TargetLocation, HBScreenPos;
    local rotator CameraRotation;
    local float Dist, IconSize;
    local color OldDrawColor;

    if ( BlamedMonsterClass == none )
        return;

    // rjp --  don't draw the health bar if menus are open
    // exception being, the Veterancy menu

    if ( PlayerOwner.Player.GUIController.bActive && GUIController(PlayerOwner.Player.GUIController).ActivePage.Name != 'GUIVeterancyBinder' )
    {
        return;
    }

    OldDrawColor = C.DrawColor;

    C.GetCameraLocation(CameraLocation, CameraRotation);

    foreach C.ViewPort.Actor.VisibleCollidingActors(class'KFMonster',M,BlameDrawDistance,C.ViewPort.Actor.CalcViewLocation) {
        if ( ClassIsChildOf(M.class, BlamedMonsterClass) && M.Health > 0 && !M.Cloaked() ) {
            if ( M.bUseExtendedCollision)
                TargetLocation = M.Location + vect(0, 0, 1) * (M.ColHeight + M.ColOffset.Z);
            else
                TargetLocation = M.Location + vect(0, 0, 1) * M.CollisionHeight;
            Dist = VSize(TargetLocation - CameraLocation);
            IconSize = BlamedIconSize * fmax(0.5, (BlameDrawDistance - Dist) / BlameDrawDistance);
            IconSize *= float(C.SizeX) / 1024.f;

            CamDir  = vector(CameraRotation);

            // Check Distance Threshold / behind camera cut off
            if ( Dist > HealthBarCutoffDist || (Normal(TargetLocation - CameraLocation) dot CamDir) < 0 )
            {
                continue;
            }

            // Target is located behind camera
            HBScreenPos = C.WorldToScreen(TargetLocation);

            if ( HBScreenPos.X <= 0 || HBScreenPos.X >= C.SizeX || HBScreenPos.Y <= 0 || HBScreenPos.Y >= C.SizeY)
            {
                continue;
            }

            if ( FastTrace(TargetLocation, CameraLocation) )
            {
                C.SetDrawColor(192, 192, 192, 255);
                C.SetPos(HBScreenPos.X - IconSize * 0.5, HBScreenPos.Y - IconSize);
                C.DrawTile(BlamedIcon.WidgetTexture, IconSize, IconSize, 0, 0, BlamedIcon.WidgetTexture.MaterialUSize(), BlamedIcon.WidgetTexture.MaterialVSize());
            }
        }
    }

    C.DrawColor = OldDrawColor;
}


function DrawDirPointer(Canvas C, KFShopDirectionPointer DirPointer, Vector PointAt,
    int Row, int Col, optional bool bHideText, optional string TextPrefix, optional bool bRightSide,
    optional EScrnEffect Effect)
{
    local color OldDrawColor;
    local float size;
    local vector   ScreenPos, WorldPos, FixedZPos;
    local rotator  DirPointerRotation;
    local vector MyLocation;
    local actor dummy;

    if ( DirPointer == none )
        return;

    if ( bHideHud ) {
        DirPointer.bHidden = true;
        return;
    }

    if (IsStoryDialogActive()) {
        // Shift the arrow down due to story dialog display.
        ++Col;
    }

    OldDrawColor = C.DrawColor;
    switch (Effect) {
        case EFF_NONE:
            DirPointer.SetDrawScale(DirPointer.default.DrawScale);
            C.DrawColor.A = KFHUDAlpha;
            break;
        case EFF_PULSE:
            DirPointer.SetDrawScale(DirPointer.default.DrawScale * PulseAlpha / 255.0);
            C.DrawColor.A = PulseAlpha;
            break;
        case EFF_BLINK:
            DirPointer.SetDrawScale(DirPointer.default.DrawScale * BlinkAlpha / 255.0);
            C.DrawColor.A = BlinkAlpha;
            break;

    }

    size = C.SizeX / 16.0;
    if ( bRightSide )
        ScreenPos.X = c.ClipX - size * (0.8 + Row*2.1);
    else
        ScreenPos.X = size * (0.8 + Row*2.1);
    ScreenPos.Y = size * (1.0 + Col*1.5);
    WorldPos = PlayerOwner.Player.Console.ScreenToWorld(ScreenPos) * 10.f * (PlayerOwner.default.DefaultFOV / PlayerOwner.FovAngle) + PlayerOwner.CalcViewLocation;
    DirPointer.SetLocation(WorldPos);

    // Let's check for a real Z difference (i.e. different floor) doesn't make sense to rotate the arrow
    // only because the trader is a midget or placed slightly wrong
    if ( PawnOwner != none )
        MyLocation = PawnOwner.Location;
    else
        PlayerOwner.PlayerCalcView(dummy, MyLocation, DirPointerRotation);

    if ( PointAt.Z > MyLocation.Z + 50.f || PointAt.Z < MyLocation.Z - 50.f )
    {
        DirPointerRotation = rotator(PointAt - MyLocation);
    }
    else
    {
        FixedZPos = PointAt;
        FixedZPos.Z = MyLocation.Z;
        DirPointerRotation = rotator(FixedZPos - MyLocation);
    }
       DirPointer.SetRotation(DirPointerRotation);

    C.DrawActor(None, False, True); // Clear Z.
    DirPointer.bHidden = false;
    C.DrawActor(DirPointer, False, false);
    DirPointer.bHidden = true;

    if ( !bHideText ) {
        C.SetPos(ScreenPos.X, ScreenPos.Y + size * 0.5);
        DrawPointerDistance(C, PointAt, TextPrefix, MyLocation);
    }
    C.DrawColor = OldDrawColor;
}

// must be called only from DrawDirPointer!
protected function DrawPointerDistance(Canvas C, Vector PointAt, string TextPrefix, Vector MyLocation)
{
    local int       FontSize;
    local float     XL, YL;
    local string    S;

    S = TextPrefix $ int(VSize(PointAt - MyLocation) / 50) $ DistanceUnitString;
    if ( C.ClipX <= 800 )
        FontSize = 7;
    else if ( C.ClipX <= 1024 )
        FontSize = 6;
    else if ( C.ClipX < 1400 )
        FontSize = 5;
    else if ( C.ClipX < 1700 )
        FontSize = 4;
    else
        FontSize = 3;
    C.Font = LoadFont(FontSize);
    C.StrLen(S, XL, YL);
    C.CurX -= XL/2;
    C.DrawText(S);
}


function DisplayPortrait(PlayerReplicationInfo PRI)
{
    local Material NewPortrait;
    local ScrnCustomPRI CPRI;

    if ( LastPlayerIDTalking > 0 )
        return;

    CPRI = class'ScrnCustomPRI'.static.FindMe(PRI);
    if ( CPRI != none )
        NewPortrait = CPRI.GetAvatar();

    if ( NewPortrait != none )
        bSpecialPortrait = true;
    else {
        NewPortrait = PRI.GetPortrait();
        bSpecialPortrait = false;
    }

    if ( NewPortrait == None )
        return;

    if ( Portrait == None )
        PortraitX = 1;

    Portrait = NewPortrait;
    PortraitTime = Level.TimeSeconds + 3;
    PortraitPRI = PRI;
}

// seems like I'm the first who removed that bloody "final" mark  -- PooSH
function DrawPortraitSE( Canvas C )
{
    local float PortraitWidth, PortraitHeight, Margin, XL, YL, X, Y;
    local int FontIdx;
    local ScrnCustomPRI PortraitScrnPRI;
    local Material M;

    PortraitWidth = 0.125 * C.ClipY;
    if ( bSpecialPortrait && Portrait != TraderPortrait )
        PortraitHeight = PortraitWidth * Portrait.MaterialVSize() / Portrait.MaterialUSize();
    else
        PortraitHeight = 1.5 * PortraitWidth;

    Margin = 0.025*PortraitWidth;
    X = -PortraitWidth * PortraitX + Margin;
    Y = (C.ClipY - PortraitHeight)/2 + Margin;

    // name
    if ( PortraitPRI != None )
    {
        if ( PortraitPRI.Team != None && PortraitPRI.Team.TeamIndex < 2 )
            C.DrawColor = TextColors[PortraitPRI.Team.TeamIndex];

        FontIdx = -2;
        do {
            C.Font = GetFontSizeIndex(C, FontIdx);
            ScrnScoreBoardClass.Static.TextSizeCountrySE(C,PortraitPRI,XL,YL);
        }until ( XL <= PortraitWidth || --FontIdx < -8 );

        // shift portrait up if it gets overlaped with console messages
        if ( Y + (1.07 * PortraitHeight + YL) > MsgTopY )
            Y = MsgTopY - 1.07 * PortraitHeight - YL;

        if ( XL > PortraitWidth )
            ScrnScoreBoardClass.Static.DrawCountryNameSE(C,PortraitPRI, C.ClipY/256 - PortraitWidth*PortraitX, Y + 1.06 * PortraitHeight); // align left
        else
            ScrnScoreBoardClass.Static.DrawCountryNameSE(C,PortraitPRI,C.ClipY/256 - PortraitWidth*PortraitX + (PortraitWidth - XL)/2, Y + 1.06 * PortraitHeight); // align center
    }
    else if ( Portrait == TraderPortrait )
    {
        C.DrawColor = WhiteColor;
        C.Font = GetFontSizeIndex(C, -2);
        C.TextSize(TraderString, XL, YL);
        // shift portrait up if it gets overlaped with console messages
        if ( ConsoleMessagePosY < 0.5 && (Y + 1.07 * PortraitHeight + YL) > MsgTopY )
            Y = MsgTopY - 1.07 * PortraitHeight - YL;
        C.SetPos(C.ClipY / 256 - PortraitWidth * PortraitX + 0.5 * (PortraitWidth - XL), Y + 1.06 * PortraitHeight);
        C.DrawTextClipped(TraderString,true);
    }

    // black background prevents alpha/mask flickering on portraits
    C.SetPos(X, Y);
    C.DrawColor = BlackColor;
    C.DrawTileStretched(WhiteMaterial, PortraitWidth, PortraitHeight);
    C.DrawColor = WhiteColor;
    C.SetPos(X, Y);
    C.DrawTile(Portrait, PortraitWidth, PortraitHeight, 0, 0, Portrait.MaterialUSize(), Portrait.MaterialVSize());

    if ( !bSpecialPortrait ) {
        PortraitScrnPRI = class'ScrnCustomPRI'.static.FindMe(PortraitPRI);
        if ( PortraitScrnPRI != none )
            M = PortraitScrnPRI.GetClanIcon();
        if ( M != none && M != Portrait ) {
            C.SetPos(X + PortraitWidth/2, Y + PortraitHeight - PortraitWidth/2);
            C.DrawColor.A = 160;
            C.DrawTile(M, PortraitWidth/2, PortraitWidth/2, 0, 0, M.MaterialUSize(), M.MaterialVSize());
            C.DrawColor.A = 255;
        }
    }


    C.DrawColor = C.static.MakeColor(160, 160, 160);
    C.SetPos(X, Y);
    C.DrawTile( Material'kf_fx_trip_t.Misc.KFModuNoise', PortraitWidth, PortraitHeight, 0.0, 0.0, 512, 512 );

    C.DrawColor = WhiteColor;
    C.SetPos(X - Margin, Y - Margin);
    C.DrawTileStretched(texture'InterfaceContent.Menu.BorderBoxA1', PortraitWidth + 2*Margin, PortraitHeight + 2*Margin);
}

function DrawFirstPersonSpectatorHUD(Canvas C)
{
    local String S;
    local float TempSize, XL, YL;
    local Material M;

    // player name
    C.SetDrawColor(200, 200, 200, KFHUDAlpha);
    C.Font = GetFontSizeIndex(C, -4);
    C.TextSize(strFollowing, XL, YL);
    c.SetPos((c.ClipX-XL)/2, 0);
    c.DrawText(strFollowing);

    if ( bSpectatingZED ) {
        s = KFMonster(PawnOwner).MenuName;
        C.Font = LoadWaitingFont(1);
        C.SetDrawColor(100, 0, 0, KFHUDAlpha);
        C.TextSize(s, XL, TempSize);
        c.SetPos((c.ClipX-XL)/2, YL);
        c.DrawText(s);
    }
    else {
        C.Font = GetFontSizeIndex(C, 0);
        C.DrawColor = WhiteAlphaColor;
        ScrnScoreBoardClass.Static.TextSizeCountrySE(C,PawnOwner.PlayerReplicationInfo,XL,TempSize);
        ScrnScoreBoardClass.Static.DrawCountryNameSE(C,PawnOwner.PlayerReplicationInfo,(c.ClipX-XL)/2,YL);

        C.DrawColor = WhiteAlphaColor;

        // AVATAR AND CLAN ICON
        if (ScrnPRI != none && !bShowScoreboard) {
            M = ScrnPRI.GetSpecialIcon();
            if (M != none) {
                TempSize = c.ClipY * 0.05;
                C.SetPos((c.ClipX-XL)/2 - TempSize - 10, 0);
                C.DrawTile(M, TempSize, TempSize, 0, 0, M.MaterialUSize(), M.MaterialVSize());

                if (ScrnPRI.GetClanIcon() != M) {
                    M = ScrnPRI.GetClanIcon();
                    if (M != none) {
                        C.SetPos((c.ClipX+XL)/2 + 10, 0);
                        C.DrawTile(M, TempSize, TempSize, 0, 0, M.MaterialUSize(), M.MaterialVSize());
                    }
                }
            }
        }

        // weapon icon
        if ( OwnerWeaponClass != none && OwnerWeaponClass.default.TraderInfoTexture != none ) {
            TempSize = c.ClipY * 0.2;
            C.SetPos((c.ClipX-TempSize)/2, c.ClipY - TempSize);
            C.DrawTile(OwnerWeaponClass.default.TraderInfoTexture, TempSize, TempSize, 0, 0,
                    OwnerWeaponClass.default.TraderInfoTexture.MaterialUSize(),
                    OwnerWeaponClass.default.TraderInfoTexture.MaterialVSize());
        }
    }
}

function DrawPlayerInfos(Canvas C)
{
    local KFPawn KFBuddy;
    local vector CamPos, ViewDir, ScreenPos;
    local rotator CamRot;

    // Grab our View Direction
    C.GetCameraLocation(CamPos,CamRot);
    ViewDir = vector(CamRot);

    // Draw the Name, Health, Armor, and Veterancy above other players (using this way to fix portal's beacon errors).
    foreach VisibleCollidingActors(class'KFPawn', KFBuddy, 1000.f, CamPos) {
        KFBuddy.bNoTeamBeacon = true;
        if ( KFBuddy.PlayerReplicationInfo != none && KFBuddy.Health > 0 && KFBuddy != PlayerOwner.Pawn
                && ((KFBuddy.Location - CamPos) Dot ViewDir) > 0.8 )
        {
            ScreenPos = C.WorldToScreen(KFBuddy.Location + vect(0,0,1) * KFBuddy.CollisionHeight * PlayerInfoOffset);
            if( ScreenPos.X>=0 && ScreenPos.Y>=0 && ScreenPos.X<=C.ClipX && ScreenPos.Y<=C.ClipY )
                DrawPlayerInfo(C, KFBuddy, ScreenPos.X, ScreenPos.Y);
        }
    }
}

function DrawHud(Canvas C)
{
    if ( bDebugSpectatingHUD ) {
        DrawSpectatingHud(C);
        return;
    }

    RenderDelta = Level.TimeSeconds - LastHUDRenderTime;
    LastHUDRenderTime = Level.TimeSeconds;

    if ( FontsPrecached < 2 )
        PrecacheFonts(C);

    UpdateHud();

    PassStyle = STY_Modulated;
    DrawModOverlay(C);

    if ( bUseBloom )
        PlayerOwner.PostFX_SetActive(0, true);

    if ( bHideHud ) {
        // Draw fade effects even if the hud is hidden so poeple can't just turn off thier hud
        C.Style = ERenderStyle.STY_Alpha;
        DrawFadeEffect(C);
        return;
    }

    if ( KFPRI != none && KFPRI.bViewingMatineeCinematic ) {
        PassStyle = STY_Alpha;
        DrawCinematicHUD(C);
    }
    else {
        if ( bShowTargeting )
            DrawTargeting(C);

        PassStyle = STY_Alpha;
        DrawPlayerInfos(C);
        DrawMarks(C);

        DrawDamageIndicators(C);
        DrawHudPassA(C);
        DrawHudPassC(C);

        if ( ScrnPC != none && ScrnPC.ActiveNote != none ) {
            if( PlayerOwner.Pawn == none )
                ScrnPC.ActiveNote = None;
            else
                ScrnPC.ActiveNote.RenderNote(C);
        }

        PassStyle = STY_None;
        DisplayLocalMessages(C);
        DrawWeaponName(C);
        DrawVehicleName(C);

        PassStyle = STY_Alpha;

        if ( KFGRI != none && KFGRI.EndGameType > 0 )
        {
            DrawEndGameHUD(C, KFGRI.EndGameType==2);
            return;
        }

        RenderFlash(C);
        C.Style = PassStyle;
        DrawKFHUDTextElements(C);
    }

    if ( bShowNotification )
        DrawPopupNotification(C);
}

// a lot of copy-paste job, because some devs are using "final" mark too much
function DrawSpectatingHud(Canvas C)
{
    local bool bGameEnded, bSpecHUD;

    DrawModOverlay(C);

    if( bHideHud )
        return;

    if (bDebugSpectatingHUD)
        bSpecHUD = true; // a hack for debugging. bDebugSpectatingHUD MUST be false one release!
    else
        bSpecHUD = ScrnPC != none && ScrnPC.IsFreeSpec();

    PlayerOwner.PostFX_SetActive(0, false);

    DrawPlayerInfos(C);
    DrawMarks(C);

    DrawFadeEffect(C);

    if ( ScrnPC != none && ScrnPC.ActiveNote != none )
        ScrnPC.ActiveNote = none;

    bGameEnded = KFGRI != none && KFGRI.EndGameType > 0;
    if( bGameEnded ) {
        if( KFGRI.EndGameType == 2 ) {
            DrawEndGameHUD(C, True);
            DrawStoryHUDInfo(C);
        }
        else {
            DrawEndGameHUD(C, False);
        }
    }

    if ( !bSpecHUD ) {
        DrawKFHUDTextElements(C);
    }
    DisplayLocalMessages(C);

    if ( bShowScoreBoard && ScoreBoard != None ) {
        ScoreBoard.DrawScoreboard(C);
    }
    else if ( bSpecHUD && !bGameEnded ) {
        DrawSpecialSpectatingHUD(C);
    }

    if ( bShowPortrait && Portrait != None )
        DrawPortraitSE(C);

    if ( bDrawHint )
        DrawHint(C);

    DrawStoryHUDInfo(C);

    if ( ShowDamages > 0 )
        DrawDamage(C);
}

function DrawWaveCircle(Canvas C, Material M, float CircleSize)
{
    local float alpha;
    local int alphaSize, matSize;

    if (ScrnGRI != none && ScrnGRI.ZedTimeValue < ScrnGRI.ZedTimeValueScale && ScrnPC != none) {
        if (ScrnPC.bZEDTimeActive) {
            alpha = (Level.TimeSeconds - ScrnPC.ZedTimeStart) * 1.1/Level.TimeDilation / ScrnGRI.ZEDTimeDuration;
        }
        else {
            alpha = 1.0 - ScrnGRI.ZedTimeValue / ScrnGRI.ZedTimeValueScale;
        }
        alpha = fclamp(alpha, 0.0, 1.0);
        alphaSize = CircleSize * alpha;
        matSize = 256 * alpha;
    }

    if (alphaSize > 0 && matSize > 0) {
        C.SetDrawColor(255, 255, 255, 128);
        C.SetPos(C.ClipX - CircleSize, 2);
        C.DrawTile(M, CircleSize, alphaSize, 0, 0, 256, matSize);

        C.SetDrawColor(255, 255, 255, 255);
        C.SetPos(C.ClipX - CircleSize, 2 + alphaSize);
        C.DrawTile(M, CircleSize, CircleSize - alphaSize, 0, matSize, 256, 256 - matSize);
    }
    else {
        C.SetDrawColor(255, 255, 255, KFHUDAlpha);
        C.SetPos(C.ClipX - CircleSize, 2);
        C.DrawTile(M, CircleSize, CircleSize, 0, 0, 256, 256);
    }
}

function OverrideWaveCounterText(Canvas C, out string S);

function DrawWaveInfo(Canvas C)
{
    local float XL, YL, Y, Y2;
    local int NumZombies, Counter;
    local string S;
    local float ResScale, CircleSize;

    ResScale =  C.SizeX / 1024.0;
    CircleSize = FMin(128 * ResScale,128);
    C.FontScaleX = FMin(ResScale,1.f);
    C.FontScaleY = FMin(ResScale,1.f);

    // Countdown Text
    Y = CircleSize/2;
    if (!KFGRI.bWaveInProgress || (ScrnGRI != none && (ScrnGRI.WaveEndRule == 2 || ScrnGRI.WaveEndRule == 9))) {
        DrawWaveCircle(C, WaveCircleClockBG[TeamIndex], CircleSize);

        if (KFGRI.TimeToNextWave >= 0) {
            Counter = KFGRI.TimeToNextWave / 60;
            NumZombies = KFGRI.TimeToNextWave - (Counter * 60);

            S = Eval((Counter >= 10), string(Counter), "0" $ Counter) $ ":" $ Eval((NumZombies >= 10), string(NumZombies), "0" $ NumZombies);
            C.Font = LoadFont(2);
            C.Strlen(S, XL, YL);
            C.DrawColor = TextColors[TeamIndex];
            Y = CircleSize/2 - YL / 2;
            C.SetPos(C.ClipX - CircleSize/2 - (XL / 2), Y);
            C.DrawText(S, False);
            Y += YL * 0.9;
        }
        else if (ScrnGRI != none && ScrnGRI.WaveEndRule == 9) {
            // RULE_ReachTrader
            C.DrawColor = TextColors[TeamIndex];

            C.Font = LoadFont(4);
            S = strReachTrader2;
            C.Strlen(S, XL, YL);
            Y = CircleSize/2 - YL/2;
            C.SetPos(C.ClipX - CircleSize/2 - (XL / 2), Y);
            C.DrawText(S, False);
            Y2 = Y;
            Y += YL * 0.9;

            C.Font = LoadFont(5);
            S = strReachTrader1;
            C.Strlen(S, XL, YL);
            Y2 -= YL * 0.9;
            C.SetPos(C.ClipX - CircleSize/2 - (XL / 2), Y2);
            C.DrawText(S, False);
        }
    }
    else {
        DrawWaveCircle(C, WaveCircleBG[TeamIndex], CircleSize);

        Counter = KFGRI.MaxMonsters;
        if (ScrnGRI != none) {
            switch (ScrnGRI.WaveEndRule) {
                case 3:  // RULE_EarnDosh
                case 5:  // RULE_GrabDosh
                case 6:  // RULE_GrabDoshZed
                    C.SetPos(C.ClipX - CircleSize/2 - CircleSize/8, 8);
                    if ( KFPRI != none && KFPRI.Team != none ) {
                        C.DrawColor = TeamColors[KFPRI.Team.TeamIndex];
                        C.DrawColor.A = 255;
                    }
                    C.DrawTile(Texture'ScrnTex.HUD.Hud_Pound_Symbol_BW', CircleSize/4, CircleSize/4, 0, 0, 64, 64);
                    Counter = ScrnGRI.WaveCounter;
                    break;

                case 7:  // RULE_GrabAmmo
                    C.SetPos(C.ClipX - CircleSize/2 - CircleSize/8, 8);
                    C.SetDrawColor(255, 255, 255, 255);
                    C.DrawTile(ClipsIcon.WidgetTexture, CircleSize/4, CircleSize/4, 0, 0, ClipsIcon.TextureCoords.X2, ClipsIcon.TextureCoords.Y2);
                    Counter = ScrnGRI.WaveCounter;
                    break;

                case 8:  // RULE_KillSpecial
                    Counter = ScrnGRI.WaveCounter;
                    break;
            }
        }
        C.DrawColor = TextColors[TeamIndex];
        C.Font = LoadFont(1);
        S = eval(Counter >= 0, string(Counter), "?");
        OverrideWaveCounterText(C, S);
        C.Strlen(S, XL, YL);
        if (XL > CircleSize * 0.75) {
            C.Font = LoadFont(2);
            C.Strlen(S, XL, YL);
        }
        Y = CircleSize/2 - (YL / 1.5);
        C.SetPos(C.ClipX - CircleSize/2 - (XL / 2), Y);
        C.DrawText(S);
        Y += YL * 0.9;
    }

    if( KFGRI.bWaveInProgress ) {
        // Show the number of waves
        C.Font = LoadFont(7);
        C.Strlen(WaveString, XL, YL);
        C.SetPos(C.ClipX - CircleSize/2 - (XL / 2), Y);
        C.DrawText(WaveString);
        Y += YL * 0.9;

        C.Font = LoadFont(5);
        S = string(KFGRI.WaveNumber + 1) $ "/" $ string(KFGRI.FinalWave);
        C.Strlen(S, XL, YL);
        C.SetPos(C.ClipX - CircleSize/2 - (XL / 2), Y);
        C.DrawText(S);
    }

    C.FontScaleX = 1;
    C.FontScaleY = 1;
}

function DrawKFHUDTextElements(Canvas C)
{
    if ( PlayerOwner == none || KFGRI == none || !KFGRI.bMatchHasBegun || ScrnPC.bShopping )
        return;

    if( KF_StoryGRI(Level.GRI) != none )
        return; // DrawStoryHUDInfo is used instead

    DrawWaveInfo(C);

    if ( KFPRI == none || KFPRI.Team == none || KFPRI.bOnlySpectator || PawnOwner == none )
        return;

    // Draw the shop pointer
    if ( KFGRI.CurrentShop != none && (ScrnGRI == none || ScrnGRI.bTraderArrow) ) {
        if ( ShopDirPointer == None ) {
            ShopDirPointer = Spawn(Class'KFShopDirectionPointer');
            ShopDirPointer.bHidden = true;
        }
        C.DrawColor = TextColors[TeamIndex];
        DrawDirPointer(C, ShopDirPointer,  KFGRI.CurrentShop.Location, 0, 0, false, strTrader);
    }

    if (ScrnGRI != none && ScrnPRI != none && ScrnGRI.bWaveInProgress) {
        DrawScrnObjectives(C);
    }
}

function DrawScrnObjectives(Canvas C)
{
    switch (ScrnGRI.WaveEndRule) {
        case 3: // RULE_EarnDosh
            C.SetDrawColor(92, 192, 92, KFHUDAlpha);
            DisplayObjectiveWaveCounter(C, 0, strEarnDosh);
            break;

        case 5: // RULE_GrabDosh
        case 6: // RULE_GrabDoshZed
            C.SetDrawColor(92, 192, 92, KFHUDAlpha);
            DisplayObjectiveWaveCounter(C, 0, strGrabDosh);
            break;

        case 7: // RULE_GrabAmmo
            C.SetDrawColor(0, 128, 192, KFHUDAlpha);
            DisplayObjectiveWaveCounter(C, 0, strGrabAmmo);
            break;

        case 8:  // RULE_KillSpecial
            C.DrawColor = TextColors[TeamIndex];
            DisplayObjectiveWaveCounter(C, 0, strKillBoss);
            break;

        case 9:  // RULE_ReachTrader
            C.DrawColor = TextColors[TeamIndex];
            DisplayObjectiveBool(C, 0, strReachTrader, ScrnPRI.bReachedGoal);
            if (ScrnGRI.AlivePlayers[TeamIndex] > 1) {
                C.SetDrawColor(192, 192, 92, KFHUDAlpha);
                DisplayObjective(C, 1, strStayAtTrader, ScrnGRI.ScoredPlayers[TeamIndex], ScrnGRI.AlivePlayers[TeamIndex], true);
            }
            break;
    }
}

// C&P to add CriticalOverlayTimer
function DrawModOverlay( Canvas C )
{
    local float MaxRBrighten, MaxGBrighten, MaxBBrighten;

    // We want the overlay to start black, and fade in, almost like the player opened their eyes
    // BrightFactor = 1.5;   // Not too bright.  Not too dark.  Livens things up just abit
    // Hook for Optional Vision overlay.  - Alex

    C.Style = ERenderStyle.STY_Alpha;

    if (PawnOwner==None) {
        if (CurrentZone != none || CurrentVolume != none ) {
             // Reset everything.
            LastR = 0;
            LastG = 0;
            LastB = 0;
            CurrentZone = None;
            LastZone = None;
            CurrentVolume = None;
            LastVolume = None;
            bZoneChanged = false;
            SetTimer(0.f, false);
        }
        VisionOverlay = default.VisionOverlay;

        // Dead Players see Red
        if (!PlayerOwner.IsSpectating() && SpectatorOverlay != none) {
            C.SetDrawColor(255, 255, 255, GrainAlpha);
            C.DrawTile(SpectatorOverlay, C.SizeX, C.SizeY, 0, 0, 1024, 1024);
        }
        return;
    }

    C.SetPos(0, 0);

    // if critical, pulsate.  otherwise, dont.
    if (CriticalOverlayTimer > Level.TimeSeconds)
        VisionOverlay = CriticalOverlay;
    else if ((PlayerOwner.Pawn == PawnOwner || !PlayerOwner.bBehindView)
            && PawnOwner.Health > 0 && PawnOwner.Health < 25 && Vehicle(PawnOwner) == none )
        VisionOverlay = NearDeathOverlay;
    else
        VisionOverlay = default.VisionOverlay;

    // Players can choose to turn this feature off completely.
    // conversely, setting bDistanceFog = false in a Zone
    //will cause the code to ignore that zone for a shift in RGB tint
    if ( VisionOverlay == none || (KFLevelRule != none && !KFLevelRule.bUseVisionOverlay) )
        return;

    // here we determine the maximum "brighten" amounts for each value.  CANNOT exceed 255
    MaxRBrighten = Round(LastR* (1.0 - (LastR / 255)) - 2) ;
    MaxGBrighten = Round(LastG* (1.0 - (LastG / 255)) - 2) ;
    MaxBBrighten = Round(LastB* (1.0 - (LastB / 255)) - 2) ;

    C.SetDrawColor(LastR + MaxRBrighten, LastG + MaxGBrighten, LastB + MaxBBrighten, GrainAlpha);
    C.DrawTileScaled(VisionOverlay, C.SizeX, C.SizeY);  //,0,0,1024,1024);

    // Here we change over the Zone.
    // What happens of importance is
    // A.  Set Old Zone to current
    // B.  Set New Zone
    // C.  Set Color info up for use by Tick()

    // if we're in a new zone or volume without distance fog...just , dont touch anything.
    // the physicsvolume check is abit screwy because the player is always in a volume called "DefaultPhyicsVolume"
    // so we've gotta make sure that the return checks take this into consideration.

    // This block of code here just makes sure that if we've already got a tint, and we step into a zone/volume without
    // bDistanceFog, our current tint is not affected.
    // a.  If I'm in a zone and its not bDistanceFog. AND IM NOT IN A PHYSICSVOLUME. Just a zone.
    // b.  If I'm in a Volume
    if ( !PawnOwner.Region.Zone.bDistanceFog &&
         DefaultPhysicsVolume(PawnOwner.PhysicsVolume)==None && !PawnOwner.PhysicsVolume.bDistanceFog )
        return;

    if ( !bZoneChanged )
    {
        // Grab the most recent zone info from our PRI
        // Only update if it's different
        // EDIT:  AND HAS bDISTANCEFOG true
        if ( CurrentZone!=PawnOwner.Region.Zone || (DefaultPhysicsVolume(PawnOwner.PhysicsVolume) == None &&
             CurrentVolume != PawnOwner.PhysicsVolume) )
        {
            if ( CurrentZone != none )
                LastZone = CurrentZone;
            else if ( CurrentVolume != none )
                LastVolume = CurrentVolume;

            // This is for all occasions where we're either in a Levelinfo handled zone
            // Or a zoneinfo.
            // If we're in a LevelInfo / ZoneInfo  and NOT touching a Volume.  Set current Zone
            if ( PawnOwner.Region.Zone.bDistanceFog && DefaultPhysicsVolume(PawnOwner.PhysicsVolume)!= none && !PawnOwner.Region.Zone.bNoKFColorCorrection )
            {
                CurrentVolume = none;
                CurrentZone = PawnOwner.Region.Zone;
            }
            else if ( DefaultPhysicsVolume(PawnOwner.PhysicsVolume) == None && PawnOwner.PhysicsVolume.bDistanceFog && !PawnOwner.PhysicsVolume.bNoKFColorCorrection)
            {
                CurrentZone = none;
                CurrentVolume = PawnOwner.PhysicsVolume;
            }

            if ( CurrentVolume != none )
                LastZone = none;
            else if ( CurrentZone != none )
                LastVolume = none;

            if ( LastZone != none )
            {
                if( LastZone.bNewKFColorCorrection )
                {
                    LastR = LastZone.KFOverlayColor.R;
                        LastG = LastZone.KFOverlayColor.G;
                        LastB = LastZone.KFOverlayColor.B;
                }
                else
                {
                    LastR = LastZone.DistanceFogColor.R;
                        LastG = LastZone.DistanceFogColor.G;
                        LastB = LastZone.DistanceFogColor.B;
                }
            }
            else if ( LastVolume != none )
            {
                if( LastVolume.bNewKFColorCorrection )
                {
                    LastR = LastVolume.KFOverlayColor.R;
                        LastG = LastVolume.KFOverlayColor.G;
                        LastB = LastVolume.KFOverlayColor.B;
                }
                else
                {
                        LastR = LastVolume.DistanceFogColor.R;
                        LastG = LastVolume.DistanceFogColor.G;
                        LastB = LastVolume.DistanceFogColor.B;
                }
            }
            else if ( LastZone != none && LastVolume != none )
                return;

            if ( LastZone != CurrentZone || LastVolume != CurrentVolume )
            {
                bZoneChanged = true;
                SetTimer(OverlayFadeSpeed, false);
            }
        }
    }
    if ( !bTicksTurn && bZoneChanged )
    {
        // Pass it off to the tick now
        // valueCheckout signifies that none of the three values have been
        // altered by Tick() yet.

        // BOUNCE IT BACK! :D
        ValueCheckOut = 0;
        bTicksTurn = true;
        SetTimer(OverlayFadeSpeed, false);
    }
}


function DrawSpecialSpectatingHUD(Canvas C)
{
    local float XL, YL;
    local string S;
    local int i, d;

    if ( KFGRI == none || !KFGRI.bMatchHasBegun )
        return;

    C.Font = LoadWaitingFont(SpecHeaderFont); // 0 - big, 1 - smaller
    C.DrawColor = WhiteColor;
    C.DrawColor.A = KFHUDAlpha;

    // draw time, if game is not finished yet
    if ( KFGRI.EndGameType == 0 && KFGRI.ElapsedTime > 0 ) {
        // total time
        C.SetPos(0, 0);
        C.DrawText(class'ScrnFunctions'.static.FormatTime(KFGRI.ElapsedTime));

        // wave num
        S = WaveString @ string(KFGRI.WaveNumber + 1);
        C.TextSize(S, XL, YL);
        C.SetPos((C.ClipX-XL)*0.5, 0);
        C.DrawText(S);

        // number of zeds
        if (bDrawSpecWaveInfo) {
            DrawWaveInfo(C);
        }
        else {
            if (KFGRI.bWaveInProgress) {
                S = string(KFGRI.MaxMonsters);
            }
            else {
                s = class'ScrnFunctions'.static.FormatTime(KFGRI.TimeToNextWave);
            }
            C.TextSize(S, XL, YL);
            C.SetPos(C.ClipX-XL, 0);
            C.DrawText(S);
        }
    }

    // deaths
    if ( bDrawSpecDeaths ) {
        d = 0;
        for ( i = 0; i < KFGRI.PRIArray.Length; i++) {
            if ( !KFGRI.PRIArray[i].bOnlySpectator )
                d += KFGRI.PRIArray[i].Deaths;
        }
        if ( d > 0 ) {
            C.Font = LoadWaitingFont(SpecHeaderFont); // 0 - big, 1 - smaller
            C.DrawColor = WhiteColor;
            C.DrawColor.A = KFHUDAlpha;
            S = string(d);
            C.TextSize(S, XL, YL);
            C.SetPos(c.ClipY*0.01, c.ClipY*0.99 - YL/2);
            C.DrawTile(ScrnScoreBoardClass.default.DeathIcon, YL/2, YL/2, 0, 0, ScrnScoreBoardClass.default.DeathIcon.MaterialUSize(), ScrnScoreBoardClass.default.DeathIcon.MaterialVSize());
            C.SetPos(c.ClipY*0.01 + YL/2, c.ClipY*0.99 - YL);
            C.DrawText(S);
        }
    }

    if (bSpecDrawWeapons) {
        DrawSpecWeapons(C);
    }
}

function DrawSpecWeapons(Canvas C)
{
    local int i, count;
    local float TempX, TempY, TempWidth, TempHeight;
    local Material Icon;

    if (ScrnPawnOwner == none)
        return;

    for (i = 0; i < 4; ++i) {
        if (ScrnPC.SpecWeapons[i] != none)
            ++count;
    }
    if (count == 0)
        return;

    C.Style = ERenderStyle.STY_Alpha;
    C.DrawColor = WhiteColor;
    C.DrawColor.A = KFHUDAlpha;

    TempWidth = InventoryBoxWidth * C.ClipX * SpecWeaponsScale;
    TempHeight = InventoryBoxHeight * C.ClipX * SpecWeaponsScale;
    TempX = C.ClipX - TempWidth;
    TempX -= C.ClipX * SpecWeaponsRightOffsetX;

    TempY = (C.ClipY - TempHeight * count) / 2;
    TempY += C.ClipY * SpecWeaponsCenterOffsetY;

    for (i = 0; i < 4; ++i) {
        if (ScrnPC.SpecWeapons[i] == none)
            continue;

        if (ScrnPawnOwner.SpecWeapon == ScrnPC.SpecWeapons[i]) {
            Icon = ScrnPawnOwner.SpecWeapon.default.SelectedHudImage;
        }
        else {
            Icon = ScrnPC.SpecWeapons[i].default.HudImage;
        }
        C.SetPos(TempX, TempY);
        C.DrawTile(Icon, TempWidth, TempHeight, 0, 0, 256, 192);
        TempY += TempHeight;
    }
}

// color tag support
function LocalizedMessage( class<LocalMessage> Message, optional int Switch, optional PlayerReplicationInfo RelatedPRI_1, optional PlayerReplicationInfo RelatedPRI_2, optional Object OptionalObject, optional String CriticalString)
{
    local int i;
    local PlayerReplicationInfo HUDPRI;

    if( Message == None )
        return;

    if( bIsCinematic && !ClassIsChildOf(Message,class'ActionMessage') )
        return;

    if (Message == class'WaitingMessage' && Switch == 6 && !bDoorMessages)
        return;

    if( CriticalString == "" )
    {
        if ( (PawnOwner != None) && (PawnOwner.PlayerReplicationInfo != None) )
            HUDPRI = PawnOwner.PlayerReplicationInfo;
        else
            HUDPRI = PlayerOwner.PlayerReplicationInfo;

        if ( HUDPRI == RelatedPRI_1 ) {
            CriticalString = class'ScrnFunctions'.static.ParseColorTags(
                    Message.static.GetRelatedString(Switch, RelatedPRI_1, RelatedPRI_2, OptionalObject), HUDPRI);
        }
        else {
            CriticalString = class'ScrnFunctions'.static.ParseColorTags(
                    Message.static.GetString(Switch, RelatedPRI_1, RelatedPRI_2, OptionalObject));
        }
    }

    if( bMessageBeep && Message.default.bBeep )
        PlayerOwner.PlayBeepSound();

    if( !Message.default.bIsSpecial )
    {
        if ( PlayerOwner.bDemoOwner )
        {
            for( i=0; i<ConsoleMessageCount; i++ )
                if ( i >= ArrayCount(TextMessages) || TextMessages[i].Text == "" )
                    break;

            if ( i > 0 && TextMessages[i-1].Text == CriticalString )
                return;
        }
        AddTextMessage( CriticalString, Message,RelatedPRI_1 );
        return;
    }

    i = ArrayCount(LocalMessages);
    if( Message.default.bIsUnique )
    {
        for( i = 0; i < ArrayCount(LocalMessages); i++ )
        {
            if( LocalMessages[i].Message == None )
                continue;

            if( LocalMessages[i].Message == Message )
                break;

            if (Message == class'ScrnFakedAchMsg' && LocalMessages[i].Message == class'ScrnAchievementEarnedMsg')
                break;
        }
    }
    else if ( Message.default.bIsPartiallyUnique || PlayerOwner.bDemoOwner )
    {
        for( i = 0; i < ArrayCount(LocalMessages); i++ )
        {
            if( LocalMessages[i].Message == None )
                continue;

            if( ( LocalMessages[i].Message == Message ) && ( LocalMessages[i].Switch == Switch ) )
                break;
        }
    }

    if( i == ArrayCount(LocalMessages) )
    {
        for( i = 0; i < ArrayCount(LocalMessages); i++ )
        {
            if( LocalMessages[i].Message == None )
                break;
        }
    }

    if( i == ArrayCount(LocalMessages) )
    {
        for( i = 0; i < ArrayCount(LocalMessages) - 1; i++ )
            LocalMessages[i] = LocalMessages[i+1];
    }

    ClearMessage( LocalMessages[i] );

    LocalMessages[i].Message = Message;
    LocalMessages[i].Switch = Switch;
    LocalMessages[i].RelatedPRI = RelatedPRI_1;
    LocalMessages[i].RelatedPRI2 = RelatedPRI_2;
    LocalMessages[i].OptionalObject = OptionalObject;
    LocalMessages[i].EndOfLife = Message.static.GetLifetime(Switch) + Level.TimeSeconds;
    LocalMessages[i].StringMessage = CriticalString;
    LocalMessages[i].LifeTime = Message.static.GetLifetime(Switch);
}

function DrawMessage( Canvas C, int i, float PosX, float PosY, out float DX, out float DY )
{
    local name mcname;

    // Don't display kill messages while Scoreboard is active - to avoid overlaping.
    if (bShowScoreboard) {
        mcname = LocalMessages[i].Message.name;
        if (mcname == 'KillsMessage' || mcname == 'NKillsMessage' || mcname == 'DamageMessage')
            return;
    }

    // fix for cases when some mutators directly write LocalMessages instead of calling LocalizedMessage()
    // e.g., MutKillMessage
    LocalMessages[i].StringMessage = class'ScrnFunctions'.static.ParseColorTags(LocalMessages[i].StringMessage,
            LocalMessages[i].RelatedPRI);
    super.DrawMessage(C, i, PosX, PosY, DX, DY);
}

function AddTextMessage(string M, class<LocalMessage> MessageClass, PlayerReplicationInfo PRI)
{
    local int i;
    local bool bSetPRI;

    M = class'ScrnFunctions'.static.ParseColorTags(M, PRI);
    if ( MessageClass==class'SayMessagePlus' ) {
        MessageClass = class'ScrnSayMessagePlus';
        bSetPRI = true;
    }
    else if ( MessageClass==class'TeamSayMessagePlus' ) {
        MessageClass = class'ScrnTeamSayMessagePlus';
        bSetPRI = true;
    }
    else if ( MessageClass==class'xDeathMessage' )
        MessageClass = class'ScrnDeathMessage';


    if( bMessageBeep && MessageClass.Default.bBeep )
        PlayerOwner.PlayBeepSound();

    for( i=0; i<ConsoleMessageCount; i++ )
    {
        if ( TextMessages[i].Text == "" )
            break;
    }
    if( i == ConsoleMessageCount )
    {
        for( i=0; i<ConsoleMessageCount-1; i++ )
            TextMessages[i] = TextMessages[i+1];
    }
    TextMessages[i].Text = M;
    TextMessages[i].MessageLife = Level.TimeSeconds + MessageClass.Default.LifeTime;
    TextMessages[i].TextColor = MessageClass.static.GetConsoleColor(PRI);
    if( bSetPRI )
        TextMessages[i].PRI = PRI;
    else
        TextMessages[i].PRI = None;
}

function Message(PlayerReplicationInfo PRI, coerce string Msg, name MsgType)
{
    local Class<LocalMessage> LocalMessageClass;
    local string s;

    if (PRI != None && MsgType == 'Say' || MsgType == 'TeamSay') {
        DisplayPortrait(PRI);
    }

    switch( MsgType )
    {
        case 'Trader':
            Msg = TraderString$":" @ Msg;
            LocalMessageClass = class'SayMessagePlus';
            PRI = None;
            break;
        case 'Voice':
        case 'Say':
            if ( PRI == None )
                return;
            Msg = ": " $ Msg;
            LocalMessageClass = class'SayMessagePlus';
            break;
        case 'TeamSay':
            if (PRI == None)
                return;
            s = PRI.GetLocationName();
            if (s == "" || s == " ") {
                Msg = ": " $ Msg;
            }
            else {
                if (Right(s, 1) == " ") {
                    // "@VehicleString" bug
                    s = left(s, len(s) - 1);
                }
                Msg = " (" $ s $ "): " $ Msg;
            }
            LocalMessageClass = class'TeamSayMessagePlus';
            break;
        case 'CriticalEvent':
            LocalMessageClass = class'KFCriticalEventPlus';
            LocalizedMessage(LocalMessageClass, 0, None, None, None, Msg);
            return;
        case 'DeathMessage':
            LocalMessageClass = class'xDeathMessage';
            break;
        case 'Msg_CashReward':
            LocalMessageClass = class'Msg_CashReward';
            break;
        default:
            LocalMessageClass = class'StringMessagePlus';
            break;
    }
    AddTextMessage(Msg, LocalMessageClass, PRI);
}


// added support of color messages
function DisplayMessages(Canvas C)
{
    local int i, j, XPos, YPos,MessageCount;
    local float XL, YL, XXL, YYL;

    for( i = 0; i < ConsoleMessageCount; i++ )
    {
        if ( TextMessages[i].Text == "" )
            break;
        else if( TextMessages[i].MessageLife < Level.TimeSeconds )
        {
            TextMessages[i].Text = "";

            if( i < ConsoleMessageCount - 1 )
            {
                for( j=i; j<ConsoleMessageCount-1; j++ )
                    TextMessages[j] = TextMessages[j+1];
            }
            TextMessages[j].Text = "";
            break;
        }
        else
            MessageCount++;
    }

    MsgTopY = (ConsoleMessagePosY * HudCanvasScale * C.SizeY) + (((1.0 - HudCanvasScale) / 2.0) * C.SizeY);
    if ( PlayerOwner == none || PlayerOwner.PlayerReplicationInfo == none || !PlayerOwner.PlayerReplicationInfo.bWaitingPlayer )
    {
        XPos = (ConsoleMessagePosX * HudCanvasScale * C.SizeX) + (((1.0 - HudCanvasScale) / 2.0) * C.SizeX);
    }
    else
    {
        XPos = (0.005 * HudCanvasScale * C.SizeX) + (((1.0 - HudCanvasScale) / 2.0) * C.SizeX);
    }

    C.Font = GetConsoleFont(C);
    C.DrawColor = LevelActionFontColor;

    C.TextSize ("A", XL, YL);

    MsgTopY -= YL * MessageCount+1; // DP_LowerLeft
    MsgTopY -= YL; // Room for typing prompt

    YPos = MsgTopY;
    for( i=0; i<MessageCount; i++ )
    {
        if ( TextMessages[i].Text == "" )
            break;

        C.SetPos( XPos, YPos );
        C.DrawColor = TextMessages[i].TextColor;
        YYL = 0;
        XXL = 0;
        if( TextMessages[i].PRI!=None )
        {
            XL = ScrnScoreBoardClass.Static.DrawCountryNameSE(C,TextMessages[i].PRI,XPos,YPos);
            C.SetPos( XPos+XL, YPos );
        }
        if( SmileyMsgs.Length!=0 )
            DrawSmileyText(TextMessages[i].Text,C,,YYL);
        else
            C.DrawText(TextMessages[i].Text,false);
        YPos += (YL+YYL);
    }
}

exec function DebugCrosshair(bool bEnable)
{
    if ( Level.NetMode == NM_Client && (PlayerOwner.PlayerReplicationInfo == none || !PlayerOwner.PlayerReplicationInfo.bOnlySpectator) )
        return;

    bCrosshairShow = bEnable;
    bShowKFDebugXHair = bEnable;
}

// copy-pated to remove RODebugMode()  -- PooSH
function DrawCrosshair (Canvas C)
{
    local float NormalScale;
    local int i, CurrentCrosshair;
    local float OldScale,OldW, CurrentCrosshairScale;
    local color CurrentCrosshairColor;
    local SpriteWidget CHtexture;

    if ( !bCrosshairShow || !bShowKFDebugXHair )
        return;

    // one more check to prevent hacks
    if ( PlayerOwner.Level.NetMode != NM_Standalone && (PlayerOwner.PlayerReplicationInfo == none || !PlayerOwner.PlayerReplicationInfo.bOnlySpectator) ) {
        bCrosshairShow = false;
        return;
    }

    if ( (PawnOwner != None) && (PawnOwner.Weapon != None) && (PawnOwner.Weapon.CustomCrosshair >= 0) )
    {
        CurrentCrosshairColor = PawnOwner.Weapon.CustomCrosshairColor;
        CurrentCrosshair = PawnOwner.Weapon.CustomCrosshair;
        CurrentCrosshairScale = PawnOwner.Weapon.CustomCrosshairScale;
        if ( PawnOwner.Weapon.CustomCrosshairTextureName != "" )
        {
            if ( PawnOwner.Weapon.CustomCrosshairTexture == None )
            {
                PawnOwner.Weapon.CustomCrosshairTexture = Texture(DynamicLoadObject(PawnOwner.Weapon.CustomCrosshairTextureName,class'Texture'));
                if ( PawnOwner.Weapon.CustomCrosshairTexture == None )
                {
                    log(PawnOwner.Weapon$" custom crosshair texture not found!");
                    PawnOwner.Weapon.CustomCrosshairTextureName = "";
                }
            }
            CHTexture = Crosshairs[0];
            CHTexture.WidgetTexture = PawnOwner.Weapon.CustomCrosshairTexture;
        }
    }
    else
    {
        CurrentCrosshair = CrosshairStyle;
        CurrentCrosshairColor = CrosshairColor;
        CurrentCrosshairScale = CrosshairScale;
    }

    CurrentCrosshair = Clamp(CurrentCrosshair, 0, Crosshairs.Length - 1);

    NormalScale = Crosshairs[CurrentCrosshair].TextureScale;
    if ( CHTexture.WidgetTexture == None )
        CHTexture = Crosshairs[CurrentCrosshair];
    CHTexture.TextureScale *= CurrentCrosshairScale;

    for( i = 0; i < ArrayCount(CHTexture.Tints); i++ )
        CHTexture.Tints[i] = CurrentCrossHairColor;

    OldScale = HudScale;
    HudScale=1;
    OldW = C.ColorModulate.W;
    C.ColorModulate.W = 1;
    DrawSpriteWidget (C, CHTexture);
    C.ColorModulate.W = OldW;
    HudScale=OldScale;
    CHTexture.TextureScale = NormalScale;

    //DrawEnemyName(C);
}

exec function DebugZedHealth(bool bEnable)
{
    if ( Level.NetMode == NM_Client && (PlayerOwner.PlayerReplicationInfo == none || !PlayerOwner.PlayerReplicationInfo.bOnlySpectator) )
        return;

    bZedHealthShow = bEnable;
}

function DrawZedHealth(Canvas C)
{
    local vector CameraLocation, CamDir, TargetLocation, HBScreenPos;
    local rotator CameraRotation;
    local float Dist;
    local float XL, YL;
    local KFMonster M;
    local color OldDrawColor;
    local string s;

    // rjp --  don't draw the health bar if menus are open
    // exception being, the Veterancy menu
    if ( PlayerOwner.Player.GUIController.bActive && GUIController(PlayerOwner.Player.GUIController).ActivePage.Name != 'GUIVeterancyBinder' )
        return;

    OldDrawColor = C.DrawColor;
    C.Font = GetFontSizeIndex(C, -4);

    C.GetCameraLocation(CameraLocation, CameraRotation);
    CamDir = vector(CameraRotation);

    foreach C.ViewPort.Actor.VisibleCollidingActors(class'KFMonster', M, 1000, C.ViewPort.Actor.CalcViewLocation) {
        if ( M.Health <= 0 )
            continue;

        TargetLocation = M.Location;
        if ( M.bUseExtendedCollision )
            TargetLocation.Z += M.ColHeight + M.ColOffset.Z;
        else
            TargetLocation.Z += M.CollisionHeight;
        Dist = VSize(TargetLocation - CameraLocation);

        // Check behind camera cut off
        if ( (Normal(TargetLocation - CameraLocation) dot CamDir) < 0 )
            continue;

        HBScreenPos = C.WorldToScreen(TargetLocation);
        if ( HBScreenPos.X <= 0 || HBScreenPos.X >= C.SizeX || HBScreenPos.Y <= 0 || HBScreenPos.Y >= C.SizeY)
            continue;

        s = M.Health $ " / " $ int(M.HealthMax + 0.01);
        C.SetDrawColor(0, 206, 0, 255);
        C.TextSize(s, XL, YL);
        C.SetPos(HBScreenPos.X - XL/2, HBScreenPos.Y - YL);
        C.DrawText(s);

        if ( M.HeadHealth > 0 ) {
            s = string(int(M.HeadHealth + 0.01));
            C.SetDrawColor(0, 100, 255, 255);
            C.TextSize(s, XL, YL);
            C.SetPos(HBScreenPos.X - XL/2, HBScreenPos.Y - YL * 2);
            C.DrawText(s);
        }
    }

    C.DrawColor = OldDrawColor;
}

exec function DisableHudHacks()
{
    bCrosshairShow = false;
    bShowKFDebugXHair = false;
    bZedHealthShow = false;
}

exec function SpecHeaderSize(byte size)
{
    if ( size == 0 || size == 1) {
        SpecHeaderFont = 1 - size;
        SaveConfig();
    }
    else
        PlayerOwner.ClientMessage("Header size must 0 (small) or 1 (big)");
}

final static function color PerkColor(int PerkLevel)
{
    if (PerkLevel <= 5)
        return default.PerkColors[0];

    PerkLevel--;
    if (class'ScrnBalance'.default.Mut.b10Stars)
        PerkLevel /= 10;
    else
        PerkLevel /= 5;

    return default.PerkColors[min(PerkLevel, default.PerkColors.length-1)];
}

final static function string ColoredPerkLevel(int PerkLevel)
{
    return class'ScrnFunctions'.static.ColorStringC(string(PerkLevel), PerkColor(PerkLevel));
}

function static Font GetStaticFontSizeIndex(Canvas C, int FontSize)
{
    if ( C.ClipY >= 384 )
        FontSize++;
    if ( C.ClipY >= 480 )
        FontSize++;
    if ( C.ClipY >= 600 )
        FontSize++;
    if ( C.ClipY >= 768 )
        FontSize++;
    if ( C.ClipY >= 900 )
        FontSize++;
    if ( C.ClipY >= 1024 )
        FontSize++;

    return LoadFontStatic(Clamp( 8-FontSize, 0, 8));
}

static function Font LoadSmallFontStatic(int i)
{
    return super.LoadSmallFontStatic(min(i, arraycount(default.SmallFontArrayNames) -1));
}

static function Font LoadMenuFontStatic(int i)
{
    return super.LoadMenuFontStatic(min(i, arraycount(default.MenuFontArrayNames) -1));
}

function SetHUDAlpha()
{
    super.SetHUDAlpha();

    CoolCashIcon.Tints[0].A = KFHUDAlpha;
    CoolCashIcon.Tints[1].A = KFHUDAlpha;
    CoolCashDigits.Tints[0].A = KFHUDAlpha;
    CoolCashDigits.Tints[1].A = KFHUDAlpha;
    SpeedBG.Tints[0].A = KFHUDAlpha;
    SpeedBG.Tints[1].A = KFHUDAlpha;
    SpeedDigits.Tints[0].A = KFHUDAlpha;
    SpeedDigits.Tints[1].A = KFHUDAlpha;
    SpeedIcon.Tints[0].A = KFHUDAlpha;
    SpeedIcon.Tints[1].A = KFHUDAlpha;
    LeftGunAmmoBG.Tints[0].A = KFHUDAlpha;
    LeftGunAmmoBG.Tints[1].A = KFHUDAlpha;
    LeftGunAmmoDigits.Tints[0].A = KFHUDAlpha;
    LeftGunAmmoDigits.Tints[1].A = KFHUDAlpha;
    LeftGunAmmoIcon.Tints[0].A = KFHUDAlpha;
    LeftGunAmmoIcon.Tints[1].A = KFHUDAlpha;
    CoolHudAmmoColor.A = KFHUDAlpha;
    WhiteAlphaColor.A = KFHUDAlpha;
    default.WhiteAlphaColor.A = KFHUDAlpha;
}

function LayoutMessage( out HudLocalizedMessage Message, Canvas C )
{
    local int FontSize;
    local class<ScrnCustomFontMsg> ScrnFontMsg;

    Message.StringMessage = class'KFGameType'.static.ParseLoadingHintNoColor(Message.StringMessage, PlayerOwner);

    ScrnFontMsg = class<ScrnCustomFontMsg>(Message.Message);
    if (ScrnFontMsg != none) {
        Message.StringFont = ScrnFontMsg.static.GetFont(self, C, Message.Switch, Message.RelatedPRI,
                Message.RelatedPRI2, PlayerOwner.PlayerReplicationInfo);
    }
    else {
        FontSize = Message.Message.static.GetFontSize(Message.Switch, Message.RelatedPRI, Message.RelatedPRI2,
                PlayerOwner.PlayerReplicationInfo);
        // Story messages extends WaitingMessage, e.g. Msg_GoldBarNotification.
        // Don't mess up with their font.
        if (Message.Message == class'WaitingMessage') {
            if (Message.Switch <= 3 || Message.Switch == 5) {
                // next wave inbound
                Message.StringFont = GetWaitingFontSizeIndex(C, FontSize);
            }
            else {
                // door messages
                Message.StringFont = GetFontSizeIndex(C, FontSize + 2 * MessageFontAdjust);
            }
        }
        else if (Message.Message == class'KFCriticalEventPlus') {
            Message.StringFont = GetFontSizeIndex(C, FontSize + MessageFontAdjust);
        }
        else if (class<ScrnWaitingMessage>(Message.Message) != none) {
            Message.StringFont = GetWaitingFontSizeIndex(C, FontSize);
        }
        else {
            Message.StringFont = GetFontSizeIndex(C, FontSize);
        }
    }
    Message.DrawColor = Message.Message.static.GetColor(Message.Switch, Message.RelatedPRI, Message.RelatedPRI2);
    Message.Message.static.GetPos(Message.Switch, Message.DrawPivot, Message.StackMode, Message.PosX, Message.PosY);
    C.Font = Message.StringFont;
    C.TextSize(Message.StringMessage, Message.DX, Message.DY);
}

function SelectWeapon()
{
    if ( ScrnHumanPawn(PawnOwner) != none && ScrnHumanPawn(PawnOwner).bQuickMeleeInProgress )
        return;  // no weapon selection during quick melee
    super.SelectWeapon();
}

exec function LeftGunAmmo(bool b)
{
    bShowLeftGunAmmo = b;
}

function DrawMark(Canvas C, int i)
{
    local vector CameraLocation, CamDir, TargetLocation, HBScreenPos;
    local rotator CameraRotation;
    local float Dist, XL, YL, y, scale;
    local color OldDrawColor;
    local string s;

    OldDrawColor = C.DrawColor;

    if (Marks[i].Target == none || Marks[i].MarkType == MARK_DOOR) {
        TargetLocation = Marks[i].Location;
    }
    else {
        TargetLocation = Marks[i].Target.Location;
        TargetLocation.Z -= Marks[i].Target.CollisionHeight;
        Marks[i].Location = TargetLocation;
    }
    C.GetCameraLocation(CameraLocation, CameraRotation);
    CamDir = vector(CameraRotation);
    Dist = VSize(TargetLocation - CameraLocation);
    // Check Distance Threshold / behind camera cut off
    if ((Normal(TargetLocation - CameraLocation) dot CamDir) < 0)
        return;

    HBScreenPos = C.WorldToScreen(TargetLocation);
    if (HBScreenPos.X <= 0 || HBScreenPos.X >= C.SizeX || HBScreenPos.Y <= 0 || HBScreenPos.Y >= C.SizeY)
        return;

    if (Dist < 1000.0) {
        // normal scale withing 20m
        scale = 1.0;
    }
    else if (Dist > 2500.0) {
        // small icons 50+m away
        scale = 0.75;
    }
    else {
        // scale icons at 20..50m
        scale = lerp((2500-Dist)/1500, 0.75, 1.0);
    }

    C.DrawColor = Marks[i].Color;
    PulseColorIf(C.DrawColor, Level.TimeSeconds < Marks[i].PulseUntil);
    MarkIconSize = scale * FMin(default.MarkIconSize * (float(C.SizeX) / 1024.f), default.MarkIconSize);
    C.Font = LoadSmallFontStatic(MarkFont);
    C.FontScaleX = scale;
    C.FontScaleY = scale;

    C.SetPos(HBScreenPos.X - MarkIconSize * 0.5, HBScreenPos.Y - MarkIconSize);
    C.DrawTile(MarkIcon, MarkIconSize, MarkIconSize, 0, 0, MarkIcon.MaterialUSize(), MarkIcon.MaterialVSize());

    y = HBScreenPos.Y;
    s = Marks[i].Caption;
    C.TextSize(s, XL, YL);
    C.SetPos(HBScreenPos.X - XL * 0.5, y);
    C.DrawText(s);
    y += YL;

    s = Marks[i].Description;
    if (s != "") {
        C.TextSize(s, XL, YL);
        C.SetPos(HBScreenPos.X - XL * 0.5, y);
        C.DrawText(s);
        y += YL;
    }

    s = int(Dist/50) $ "m";
    C.TextSize(s, XL, YL);
    C.SetPos(HBScreenPos.X - XL * 0.5, y);
    C.DrawText(s);

    C.DrawColor = OldDrawColor;
    C.FontScaleX = 1;
    C.FontScaleY = 1;
}

function DrawMarks(Canvas C)
{
    local int i;
    local bool bValid;
    local Actor A;

    for (i = 0; i < Marks.Length; ++i) {
        A = Marks[i].Target;
        bValid = Level.TimeSeconds < Marks[i].MarkLife;

        if (bValid && KFGRI.bMatchHasBegun && Level.TimeSeconds > Marks[i].PulseUntil) {
            // do not invalidate mark in first second in case ScrnPRI or KFGRI has not replicated yet
            if (Marks[i].MarkType == MARK_TRADER) {
                bValid = ScrnPRI != none && !ScrnPRI.bReachedGoal && KFGRI.bWaveInProgress;
            }
            else if (Marks[i].MarkGroup == MARK_PLAYERS || Marks[i].MarkGroup == MARK_LOCATIONS) {
                // A player mark is valid until the player is alive.
                // Medic mark disappers once the player reaches 100hp.
                // If player pawn (Target) is replicated, use its location. Otherwise, use TargetLocation.
                bValid = Marks[i].Sender.PlayerHealth > 0
                        && (Marks[i].MarkType != MARK_MEDIC || Marks[i].Sender.PlayerHealth < 100);
                Marks[i].bIgnoreTarget = (A == none);
            }
            else if (!Marks[i].bIgnoreTarget) {
                bValid = A != none && !A.bDeleteMe && !A.bHidden && (Pawn(A) == none
                        || (Pawn(A).Health > 0 && Pawn(A).Visibility >= 120));
            }
        }

        if (bValid) {
            DrawMark(C, i);
        }
        else {
            // PlayerOwner.ClientMessage("Remove mark #" $ i);
            Marks.remove(i--, 1);
        }
    }
}

static function byte GetMarkGroup(byte MarkType)
{
    return MarkType >>> 4;
}

function MarkTarget(KFPlayerReplicationInfo Sender, Actor Target, vector Location, String Caption, byte MarkType)
{
    local int i, oldest;
    local string Description;
    local byte MarkGroup;
    local float MarkLife;

    if (Sender == none || !bShowMarks)
        return;

    MarkGroup = GetMarkGroup(MarkType);
    Divide(Caption, "|", Caption, Description);

    MarkLife = MarkLifeDefault;
    switch (MarkGroup) {
        case MARK_PLAYERS:
            MarkLife = MarkLifePlayer;
            Description = class'ScrnFunctions'.static.ColoredPlayerName(Sender);
            if (KFGRI != none && !KFGRI.bWaveInProgress) {
                // twice longer marks during the trader time
                MarkLife *= 2;
            }
            break;

        case MARK_LOCATIONS:
            // never link location to an actor
            Target = none;
            MarkLife = MarkLifeLocation;
            if (MarkType != MARK_DEBUGLOC) {
                Description = class'ScrnFunctions'.static.ColoredPlayerName(Sender);
            }

            if (MarkType == MARK_CAMP) {
                // camp spot stays active untill the end of end of the trader time
                MarkLife = fclamp(KFGRI.TimeToNextWave, MarkLifeLocation, 60);
            }
            else if (MarkType == MARK_LOBBY) {
                // longer marks durign lobby
                MarkLife = 60;
            }
            break;

        case MARK_ENEMIES:
            if (Target == none) {
                MarkLife = MarkLifeNoTarget;
            }
            else if (MarkType == MARK_LASTZED && Target != none) {
                MarkLife = 600;
            }
            break;

            // else fall-through
        case MARK_ITEMS:
            if (MarkType == MARK_BASE) {
                Caption = strBaseMark;
            }
            else if (MarkType == MARK_TRADER) {
                Caption = strTraderMark;
                MarkLife = 600;
            }
            else if (MarkType == MARK_DOOR) {
                if (Caption == "") {
                    Caption = eval(Target != none, string(Target.name), strDoorMark);
                }
                MarkLife = 20;
            }
            else if (Target == none) {
                MarkLife = MarkLifeNoTarget;
            }
            break;

        default:
            if (Target == none) {
                MarkLife = MarkLifeNoTarget;
            }
    }

    if (Target == PawnOwner && PawnOwner != none) {
        // don't put mark on outselves
        UnmarkTarget(Sender, none);
        return;
    }

    i = Marks.Length;
    if (i > 0 && MarkType != MARK_DEBUGLOC) {
        if (MarkGroup == MARK_PLAYERS || MarkGroup == MARK_LOCATIONS) {
            // first iteration - a player can mark only one location or self
            for (i = 0; i < Marks.Length; ++i) {
                if (Marks[i].Sender == Sender && (Marks[i].MarkGroup == MARK_PLAYERS
                        || Marks[i].MarkGroup == MARK_LOCATIONS))
                    break;
            }
        }
        if (i == Marks.Length && Target != none) {
            // second iteration - check if the target already marked
            for (i = 0; i < Marks.Length; ++i) {
                if (Marks[i].Target == Target)
                    break;
            }
        }
    }

    if (i == Marks.Length) {
        if (i < MaxMarks) {
            // create a new mark
            i = Marks.Length;
            Marks.insert(i, 1);
        }
        else {
            // check if there are any marks from the same sender, otherwise replace the oldest one
            for (i = 1; i < Marks.Length; ++i) {
                if (Marks[oldest].Sender == Sender) {
                    if (Marks[i].Sender == Sender && Marks[i].MarkLife < Marks[oldest].MarkLife) {
                        oldest = i;
                    }
                }
                else {
                    if (Marks[i].Sender == Sender || Marks[i].MarkLife < Marks[oldest].MarkLife) {
                        oldest = i;
                    }
                }
            }
            i = oldest;
        }
    }

    Marks[i].Sender = Sender;
    Marks[i].Target = Target;
    Marks[i].bIgnoreTarget = Target == none;
    Marks[i].Location = Location;
    Marks[i].MarkGroup = MarkGroup;
    Marks[i].MarkType = MarkType;
    Marks[i].Caption = class'ScrnFunctions'.static.ParseColorTags(Caption);
    Marks[i].Description = Description;
    if (asc(Marks[i].Caption) == 27) {
        // decode color from color tag
        Marks[i].Color = class'Canvas'.static.MakeColor(
                asc(Mid(Marks[i].Caption, 1, 1)),
                asc(Mid(Marks[i].Caption, 2, 1)),
                asc(Mid(Marks[i].Caption, 3, 1)));
    }
    else if (MarkType == MARK_DOOR) {
        // draw door warnings in red
        Marks[i].Color = MarkColors[MARK_ENEMIES];
        Marks[i].bIgnoreTarget = true;
    }
    else if (MarkType == MARK_BASE && PlayerOwner.PlayerReplicationInfo.bOnlySpectator && Sender.Team != none) {
        Marks[i].Color = TeamColors[Sender.Team.TeamIndex];
    }
    else {
        Marks[i].Color = MarkColors[min(MarkGroup, MarkColors.Length - 1)];
    }
    Marks[i].MarkLife = Level.TimeSeconds + MarkLife;
    Marks[i].PulseUntil = Level.TimeSeconds + 2.0;
    // PlayerOwner.ClientMessage("Set mark #" $ i @ Caption $ " MarkType=" $ MarkType $ " MarkGroup="$MarkGroup
    //         $ " Target=" $ Target, 'log');
}

function UnmarkTarget(KFPlayerReplicationInfo Sender, Actor Target) {
    local int i;

    for (i = Marks.Length - 1; i >= 0; --i) {
        if ((Marks[i].Target == Target) || (Target == none && Marks[i].Sender == Sender)) {
            Marks.remove(i, 1);
        }
    }
}

function bool IsMarked(Actor Target)
{
    local int i;

    for (i = 0; i < Marks.Length; ++i) {
        if (Marks[i].Target == Target)
            return true;
    }
    return false;
}

function DrawObjective(Canvas C, float X, float Y, float W, float H, string Caption, int Value, optional int MaxValue)
{
    local float XL, YL;

    if (Caption != "") {
        C.Font = LoadFont(ObjFontSize);
        C.StrLen(Caption, XL, YL);
        if (XL > W) {
            C.FontScaleX = W / XL;
            C.StrLen(Caption, XL, YL);
        }
        else {
            C.FontScaleX = 1.0;
        }
        C.FontScaleY = C.FontScaleX;
    }

    C.Style = ERenderStyle.STY_Alpha;
    C.DrawColor.A = KFHUDAlpha;

    C.SetPos(X, Y);
    C.DrawTileStretched(ObjBackground, W, H);

    if (MaxValue > 0 && Value > 0) {
        C.SetPos(X, Y);
        C.DrawTileStretched(ObjProgressBar, W * fmin(1.0, float(Value) / MaxValue), H);
    }

    if (Value > 0 && Value >= MaxValue) {
        C.DrawColor.A = KFHUDAlpha / 2;
        C.SetPos(X, Y);
        C.DrawTileStretched(ObjStrike, W, H);
        C.DrawColor.A = KFHUDAlpha;
    }

    if (Caption != "") {
        C.SetPos(X + (W - XL)/2, Y + (H - YL)/2);
        C.DrawText(Caption);
        C.FontScaleX = 1.0;
        C.FontScaleY = 1.0;
    }
}

function DisplayObjective(Canvas C, int index, string Caption, int Value, optional int MaxValue,
        optional bool bTextProgress)
{
    if (bTextProgress && MaxValue > 0) {
        Caption $= " [" $ min(Value, MaxValue) $ "/" $ MaxValue $ "]";
    }
    DrawObjective(C, ObjLeft, ObjTop + Index * (ObjHeight + 4), ObjWidth, ObjHeight, Caption, Value, MaxValue);
}

function DisplayObjectiveBool(Canvas C, int index, string Caption, bool bComplete)
{
    DisplayObjective(C, index, Caption, int(bComplete), 1, false);
}

function DisplayObjectiveWaveCounter(Canvas C, int index, string Caption)
{
    if (ScrnGRI.WaveCounterMax > 0) {
        DisplayObjective(C, index, Caption, max(ScrnGRI.WaveCounterMax - ScrnGRI.WaveCounter, 0),
                ScrnGRI.WaveCounterMax, ScrnGRI.WaveCounterMax > 1);
    }
}

function float SmoothBarTransition(float NewValue, out float OldValue, out float OldTime)
{
    if (SmoothBarRate <= 0)
        return NewValue;

    if (NewValue != OldValue) {
        if (NewValue > OldValue) {
            NewValue = fmin(NewValue, OldValue + SmoothBarRate * (Level.TimeSeconds - OldTime));
        }
        else {
            NewValue = fmax(NewValue, OldValue - SmoothBarRate * (Level.TimeSeconds - OldTime));
        }
        OldValue = NewValue;
    }
    OldTime = Level.TimeSeconds;
    return NewValue;
}

function font LoadLevelActionFont()
{
    return LoadWaitingFont(0);
}


defaultproperties
{
    MinMagCapacity=5
    LowAmmoPercent=0.250
    bLowAmmoColorSwitch=true
    bShowCowboyMode=false
    texCowboy=Texture'ScrnTex.HUD.CowboyMode'
    CowboyTileY=0.02
    CowboyTileWidth=0.250
    ShowDamages=1
    DamagePopupFont=4
    DamagePopupFadeOutTime=3.000
    DamColorHeadshot=(R=0,G=100,B=255,A=255)
    DamColorFire=(R=206,G=103,B=0,A=255)
    DamColorPlayer=(R=206,G=0,B=206,A=255)
    DamColorHigh=(R=0,G=206,B=0,A=255)
    DamColorMid=(R=206,G=206,B=0,A=255)
    DamColorLow=(R=206,G=64,B=64,A=255)
    DamColorZero=(R=127,G=127,B=127,A=255)
    bShowSpeed=true
    SpeedometerX=0.85
    SpeedometerY=0.00
    SpeedometerFont=5
    bDoorMessages=true
    ChatIcon=Texture'ScrnTex.HUD.ChatIcon'

    // Same as KFX.NearDeathShader but with a transparent FallbackMaterial.
    // If the engine once fails to set up a shader, it keeps drawing the fallback until the video mode
    // changes. Without FallbackMaterial, that is the bare Diffuse: opaque blood on a white background.
    // It may happen because all MaterialSequences share their fading state, and KFX.DeSat can pick up
    // leftovers of another sequence on the map (e.g., a blinking sign).
    Begin Object Class=FinalBlend Name=NearDeathFallback
        Material=Texture'KFX.InjuredGrain'
        FrameBufferBlending=FB_Modulate
        ZWrite=false
        ZTest=false
    End Object

    Begin Object Class=Shader Name=SafeNearDeathShader
        Diffuse=MaterialSequence'KFX.DeSat'
        Opacity=MaterialSequence'KFX.DeSat'
        OutputBlending=OB_Modulate
        PerformLightingOnSpecularPass=true
        ModulateSpecular2X=true
        FallbackMaterial=FinalBlend'NearDeathFallback'
    End Object
    NearDeathOverlay=Shader'SafeNearDeathShader'
    CriticalOverlay=Shader'SafeNearDeathShader'

    DoorBarScaleX= 1.25
    DoorBarScaleY= 0.9
    SmoothBarRate=0.25
    LevelActionFontColor=(R=200,G=0,B=0,A=255)

    BlamedIcon=(WidgetTexture=Texture'ScrnTex.HUD.Crap64',RenderStyle=STY_Alpha,TextureCoords=(X2=64,Y2=64),TextureScale=0.500,PosX=0.95,PosY=0.5,ScaleMode=SM_Right,Scale=1.0,Tints[0]=(B=255,G=255,R=255,A=255),Tints[1]=(B=255,G=255,R=255,A=255))
    BlamedIconSize=32
    BlameCountdown=120
    BlameDrawDistance=800

    SingleNadeIcon=(WidgetTexture=Texture'KillingFloor2HUD.HUD.Hud_M79',RenderStyle=STY_Alpha,TextureCoords=(X2=64,Y2=64),TextureScale=0.220,PosX=0.781,PosY=0.943,ScaleMode=SM_Right,Scale=1.0,Tints[0]=(B=255,G=255,R=255,A=255),Tints[1]=(B=255,G=255,R=255,A=255))
    DoorWelderIcon=Texture'KillingFloorHUD.WeaponSelect.welder_unselected'

    // used in ScrnBuyMenuSaleList. Brought here to allow user config
    TraderGroupColor=(R=128,G=128,B=128,A=255)
    TraderActiveGroupColor=(R=192,G=192,B=255,A=255)
    TraderSelectedGroupColor=(R=192,G=192,B=255,A=255)
    TraderPriceButtonColor=(R=160,G=160,B=160,A=255)
    TraderPriceButtonDisabledColor=(R=255,G=255,B=255,A=255)
    TraderPriceButtonSelectedColor=(R=255,G=128,B=160,A=255)

    bDrawSpecDeaths=True
    bDrawSpecWaveInfo=True
    bSpecDrawWeapons=true
    SpecWeaponsScale=0.70
    SpecWeaponsRightOffsetX=0.01
    SpecWeaponsCenterOffsetY=0.07

    strFollowing="FOLLOWING:"
    strTrader="Trader: "
    strReachTrader1="GO TO"
    strReachTrader2="TRADER"
    strPendingItems="Waiting for shop items from server: "
    strMax="MAX"
    strEarnDosh="Earn dosh"
    strGrabDosh="Grab dosh"
    strGrabAmmo="Pick ammo boxes"
    strKillBoss="Kill boss"
    strReachTrader="Reach the trader"
    strStayAtTrader="Stay at the trader"
    strSurvived="SURVIVED"

    DigitsSmall=(DigitTexture=Texture'KillingFloorHUD.Generic.HUD',TextureCoords[0]=(X1=8,Y1=6,X2=32,Y2=38),TextureCoords[1]=(X1=50,Y1=6,X2=68,Y2=38),TextureCoords[2]=(X1=83,Y1=6,X2=113,Y2=38),TextureCoords[3]=(X1=129,Y1=6,X2=157,Y2=38),TextureCoords[4]=(X1=169,Y1=6,X2=197,Y2=38),TextureCoords[5]=(X1=206,Y1=6,X2=235,Y2=38),TextureCoords[6]=(X1=241,Y1=6,X2=269,Y2=38),TextureCoords[7]=(X1=285,Y1=6,X2=315,Y2=38),TextureCoords[8]=(X1=318,Y1=6,X2=348,Y2=38),TextureCoords[9]=(X1=357,Y1=6,X2=388,Y2=38),TextureCoords[10]=(X1=390,Y1=6,X2=428,Y2=38))

    // LEFT SIDE - from left to right
    HealthBG=(WidgetTexture=Texture'KillingFloorHUD.HUD.Hud_Box_128x64',RenderStyle=STY_Alpha,TextureCoords=(X2=128,Y2=64),TextureScale=0.35,PosX=0.015,PosY=0.935,ScaleMode=SM_Right,Scale=1.0,Tints[0]=(B=255,G=255,R=255,A=128),Tints[1]=(B=255,G=255,R=255,A=128))
    HealthIcon=(WidgetTexture=Texture'KillingFloorHUD.HUD.Hud_Medical_Cross',RenderStyle=STY_Alpha,TextureCoords=(X2=64,Y2=64),TextureScale=0.160,PosX=0.020,PosY=0.947,ScaleMode=SM_Right,Scale=1.0,Tints[0]=(B=255,G=255,R=255,A=255),Tints[1]=(B=255,G=255,R=255,A=255))
    HealthDigits=(RenderStyle=STY_Alpha,TextureScale=0.300,PosX=0.041,PosY=0.950,Tints[0]=(B=64,G=64,R=255,A=255),Tints[1]=(B=64,G=64,R=255,A=255))

    ArmorBG=(WidgetTexture=Texture'KillingFloorHUD.HUD.Hud_Box_128x64',RenderStyle=STY_Alpha,TextureCoords=(X2=128,Y2=64),TextureScale=0.35,PosX=0.085,PosY=0.935,ScaleMode=SM_Right,Scale=1.0,Tints[0]=(B=255,G=255,R=255,A=128),Tints[1]=(B=255,G=255,R=255,A=128))
    ArmorIcon=(WidgetTexture=Texture'KillingFloorHUD.HUD.Hud_Shield',RenderStyle=STY_Alpha,TextureCoords=(X2=64,Y2=64),TextureScale=0.200,PosX=0.090,PosY=0.945,ScaleMode=SM_Right,Scale=1.0,Tints[0]=(B=255,G=255,R=255,A=255),Tints[1]=(B=255,G=255,R=255,A=255))
    ArmorDigits=(RenderStyle=STY_Alpha,TextureScale=0.300,PosX=0.115,PosY=0.950,Tints[0]=(B=64,G=64,R=255,A=255),Tints[1]=(B=64,G=64,R=255,A=255))

    WeightBG=(WidgetTexture=Texture'KillingFloorHUD.HUD.Hud_Box_128x64',RenderStyle=STY_Alpha,TextureCoords=(X2=128,Y2=64),TextureScale=0.35,PosX=0.155,PosY=0.935,ScaleMode=SM_Right,Scale=1.0,Tints[0]=(B=255,G=255,R=255,A=255),Tints[1]=(B=255,G=255,R=255,A=255))
    WeightIcon=(WidgetTexture=Texture'KillingFloorHUD.HUD.Hud_Weight',RenderStyle=STY_Alpha,TextureCoords=(X2=64,Y2=64),TextureScale=0.200,PosX=0.160,PosY=0.945,ScaleMode=SM_Right,Scale=1.0,Tints[0]=(B=255,G=255,R=255,A=255),Tints[1]=(B=255,G=255,R=255,A=255))
    WeightDigits=(RenderStyle=STY_Alpha,TextureScale=0.300,PosX=0.185,PosY=0.950,Tints[0]=(B=64,G=64,R=255,A=255),Tints[1]=(B=64,G=64,R=255,A=255))

    SpeedBG=(WidgetTexture=Texture'KillingFloorHUD.HUD.Hud_Box_128x64',RenderStyle=STY_Alpha,TextureCoords=(X2=128,Y2=64),TextureScale=0.35,PosX=0.225,PosY=0.935,ScaleMode=SM_Right,Scale=1.0,Tints[0]=(B=255,G=255,R=255,A=255),Tints[1]=(B=255,G=255,R=255,A=255))
    SpeedIcon=(WidgetTexture=Texture'KillingFloorHUD.HUD.Hud_Lightning_Bolt',RenderStyle=STY_Alpha,TextureCoords=(X2=64,Y2=64),TextureScale=0.20,PosX=0.230,PosY=0.945,ScaleMode=SM_Right,Scale=1.0,Tints[0]=(B=255,G=255,R=255,A=255),Tints[1]=(B=255,G=255,R=255,A=255))
    SpeedDigits=(RenderStyle=STY_Alpha,TextureScale=0.300,PosX=0.251,PosY=0.950,Tints[0]=(B=64,G=64,R=255,A=255),Tints[1]=(B=64,G=64,R=255,A=255))

    QuickSyringeBG=(WidgetTexture=Texture'KillingFloorHUD.HUD.Hud_Box_128x64',RenderStyle=STY_Alpha,TextureCoords=(X2=128,Y2=64),TextureScale=0.35,PosX=0.295,PosY=0.935,Scale=1.0,Tints[0]=(B=255,G=255,R=255,A=255),Tints[1]=(B=255,G=255,R=255,A=255))
    QuickSyringeIcon=(WidgetTexture=Texture'KillingFloorHUD.HUD.Hud_Syringe',RenderStyle=STY_Alpha,TextureCoords=(X2=64,Y2=64),TextureScale=0.20,PosX=0.30,PosY=0.945,Scale=1.0,Tints[0]=(B=255,G=255,R=255,A=255),Tints[1]=(B=255,G=255,R=255,A=255))
    QuickSyringeDigits=(RenderStyle=STY_Alpha,TextureScale=0.30,PosX=0.321,PosY=0.95,Tints[0]=(B=64,G=64,R=255,A=255),Tints[1]=(B=64,G=64,R=255,A=255))

    // RIGHT SIDE - from right to left
    GrenadeBG=(WidgetTexture=Texture'KillingFloorHUD.HUD.Hud_Box_128x64',RenderStyle=STY_Alpha,TextureCoords=(X2=128,Y2=64),TextureScale=0.35,PosX=0.915,PosY=0.935,ScaleMode=SM_Right,Scale=1.0,Tints[0]=(B=255,G=255,R=255,A=255),Tints[1]=(B=255,G=255,R=255,A=255))
    GrenadeIcon=(WidgetTexture=Texture'KillingFloorHUD.HUD.Hud_Grenade',RenderStyle=STY_Alpha,TextureCoords=(X2=64,Y2=64),TextureScale=0.200,PosX=0.930,PosY=0.945,ScaleMode=SM_Right,Scale=1.0,Tints[0]=(B=255,G=255,R=255,A=255),Tints[1]=(B=255,G=255,R=255,A=255))
    GrenadeDigits=(RenderStyle=STY_Alpha,TextureScale=0.300,PosX=0.960,PosY=0.950,Tints[0]=(B=64,G=64,R=255,A=255),Tints[1]=(B=64,G=64,R=255,A=255))

    ClipsBG=(WidgetTexture=Texture'KillingFloorHUD.HUD.Hud_Box_128x64',RenderStyle=STY_Alpha,TextureCoords=(X2=128,Y2=64),TextureScale=0.35,PosX=0.845,PosY=0.935,ScaleMode=SM_Right,Scale=1.0,Tints[0]=(B=255,G=255,R=255,A=255),Tints[1]=(B=255,G=255,R=255,A=255))
    ClipsIcon=(WidgetTexture=Texture'KillingFloorHUD.HUD.Hud_Ammo_Clip',RenderStyle=STY_Alpha,TextureCoords=(X2=64,Y2=64),TextureScale=0.200,PosX=0.850,PosY=0.945,ScaleMode=SM_Right,Scale=1.0,Tints[0]=(B=255,G=255,R=255,A=255),Tints[1]=(B=255,G=255,R=255,A=255))
    ClipsDigits=(RenderStyle=STY_Alpha,TextureScale=0.300,PosX=0.875,PosY=0.950,Tints[0]=(B=64,G=64,R=255,A=255),Tints[1]=(B=64,G=64,R=255,A=255))
    WelderBG=(WidgetTexture=Texture'KillingFloorHUD.HUD.Hud_Box_128x64',RenderStyle=STY_Alpha,TextureCoords=(X2=128,Y2=64),TextureScale=0.35,PosX=0.845,PosY=0.935,Scale=1.0,Tints[0]=(B=255,G=255,R=255,A=255),Tints[1]=(B=255,G=255,R=255,A=255))
    WelderIcon=(WidgetTexture=Texture'KillingFloorHUD.HUD.Hud_Lightning_Bolt',RenderStyle=STY_Alpha,TextureCoords=(X2=64,Y2=64),TextureScale=0.200,PosX=0.850,PosY=0.945,Scale=1.0,Tints[0]=(B=255,G=255,R=255,A=255),Tints[1]=(B=255,G=255,R=255,A=255))
    WelderDigits=(RenderStyle=STY_Alpha,TextureScale=0.300,PosX=0.875,PosY=0.950,Tints[0]=(B=64,G=64,R=255,A=255),Tints[1]=(B=64,G=64,R=255,A=255))

    BulletsInClipBG=(WidgetTexture=Texture'KillingFloorHUD.HUD.Hud_Box_128x64',RenderStyle=STY_Alpha,TextureCoords=(X2=128,Y2=64),TextureScale=0.35,PosX=0.775,PosY=0.935,ScaleMode=SM_Right,Scale=1.0,Tints[0]=(B=255,G=255,R=255,A=255),Tints[1]=(B=255,G=255,R=255,A=255))
    BulletsInClipIcon=(WidgetTexture=Texture'KillingFloorHUD.HUD.Hud_Bullets',RenderStyle=STY_Alpha,TextureCoords=(X2=64,Y2=64),TextureScale=0.200,PosX=0.780,PosY=0.945,ScaleMode=SM_Right,Scale=1.0,Tints[0]=(B=255,G=255,R=255,A=255),Tints[1]=(B=255,G=255,R=255,A=255))
    BulletsInClipDigits=(RenderStyle=STY_Alpha,TextureScale=0.300,PosX=0.803,PosY=0.950,Tints[0]=(B=64,G=64,R=255,A=255),Tints[1]=(B=64,G=64,R=255,A=255))

    LeftGunAmmoBG=(WidgetTexture=Texture'KillingFloorHUD.HUD.Hud_Box_128x64',RenderStyle=STY_Alpha,TextureCoords=(X2=128,Y2=64),TextureScale=0.35,PosX=0.705,PosY=0.935,ScaleMode=SM_Right,Scale=1.0,Tints[0]=(B=255,G=255,R=255,A=255),Tints[1]=(B=255,G=255,R=255,A=255))
    LeftGunAmmoIcon=(WidgetTexture=Texture'KillingFloorHUD.HUD.Hud_Bullets',RenderStyle=STY_Alpha,TextureCoords=(X2=64,Y2=64),TextureScale=0.200,PosX=0.710,PosY=0.945,ScaleMode=SM_Right,Scale=1.0,Tints[0]=(B=255,G=255,R=255,A=255),Tints[1]=(B=255,G=255,R=255,A=255))
    LeftGunAmmoDigits=(RenderStyle=STY_Alpha,TextureScale=0.300,PosX=0.733,PosY=0.950,Tints[0]=(B=64,G=64,R=255,A=255),Tints[1]=(B=64,G=64,R=255,A=255))
    SecondaryClipsBG=(WidgetTexture=Texture'KillingFloorHUD.HUD.Hud_Box_128x64',RenderStyle=STY_Alpha,TextureCoords=(X2=128,Y2=64),TextureScale=0.35,PosX=0.705,PosY=0.935,ScaleMode=SM_Right,Scale=1.0,Tints[0]=(B=255,G=255,R=255,A=255),Tints[1]=(B=255,G=255,R=255,A=255))
    SecondaryClipsIcon=(WidgetTexture=Texture'KillingFloor2HUD.HUD.Hud_M79',RenderStyle=STY_Alpha,TextureCoords=(X2=64,Y2=64),TextureScale=0.220,PosX=0.704,PosY=0.943,ScaleMode=SM_Right,Scale=1.0,Tints[0]=(B=255,G=255,R=255,A=255),Tints[1]=(B=255,G=255,R=255,A=255))
    SecondaryClipsDigits=(RenderStyle=STY_Alpha,TextureScale=0.300,PosX=0.731,PosY=0.950,Tints[0]=(B=64,G=64,R=255,A=255),Tints[1]=(B=64,G=64,R=255,A=255))
    FlashlightBG=(WidgetTexture=Texture'KillingFloorHUD.HUD.Hud_Box_128x64',RenderStyle=STY_Alpha,TextureCoords=(X2=128,Y2=64),TextureScale=0.35,PosX=0.705,PosY=0.935,Scale=1.0,Tints[0]=(B=255,G=255,R=255,A=255),Tints[1]=(B=255,G=255,R=255,A=255))
    FlashlightIcon=(WidgetTexture=Texture'KillingFloorHUD.HUD.Hud_Flashlight',RenderStyle=STY_Alpha,TextureCoords=(X2=64,Y2=64),TextureScale=0.310,PosX=0.704,PosY=0.938,Scale=1.0,Tints[0]=(B=255,G=255,R=255,A=255),Tints[1]=(B=255,G=255,R=255,A=255))
    FlashlightOffIcon=(WidgetTexture=Texture'KillingFloorHUD.HUD.Hud_Flashlight_Off',RenderStyle=STY_Alpha,TextureCoords=(X2=64,Y2=64),TextureScale=0.310,PosX=0.704,PosY=0.938,Scale=1.0,Tints[0]=(B=255,G=255,R=255,A=255),Tints[1]=(B=255,G=255,R=255,A=255))
    FlashlightDigits=(RenderStyle=STY_Alpha,TextureScale=0.300,PosX=0.731,PosY=0.950,Tints[0]=(B=64,G=64,R=255,A=255),Tints[1]=(B=64,G=64,R=255,A=255))
    MedicGunBG=(WidgetTexture=Texture'KillingFloorHUD.HUD.Hud_Box_128x64',RenderStyle=STY_Alpha,TextureCoords=(X2=128,Y2=64),TextureScale=0.35,PosX=0.705,PosY=0.935,Scale=1.0,Tints[0]=(B=255,G=255,R=255,A=255),Tints[1]=(B=255,G=255,R=255,A=255))
    MedicGunIcon=(WidgetTexture=Texture'KillingFloorHUD.HUD.Hud_Syringe',RenderStyle=STY_Alpha,TextureCoords=(X2=64,Y2=64),TextureScale=0.200,PosX=0.707500,PosY=0.945,Scale=1.0,Tints[0]=(B=255,G=255,R=255,A=255),Tints[1]=(B=255,G=255,R=255,A=255))
    MedicGunDigits=(RenderStyle=STY_Alpha,TextureScale=0.300,PosX=0.731,PosY=0.950,Tints[0]=(B=64,G=64,R=255,A=255),Tints[1]=(B=64,G=64,R=255,A=255))

    SyringeBG=(WidgetTexture=Texture'KillingFloorHUD.HUD.Hud_Box_128x64',RenderStyle=STY_Alpha,TextureCoords=(X2=128,Y2=64),TextureScale=0.35,PosX=0.845,PosY=0.935,Scale=1.0,Tints[0]=(B=255,G=255,R=255,A=255),Tints[1]=(B=255,G=255,R=255,A=255))
    SyringeIcon=(WidgetTexture=Texture'KillingFloorHUD.HUD.Hud_Syringe',RenderStyle=STY_Alpha,TextureCoords=(X2=64,Y2=64),TextureScale=0.200,PosX=0.850,PosY=0.945,Scale=1.0,Tints[0]=(B=255,G=255,R=255,A=255),Tints[1]=(B=255,G=255,R=255,A=255))
    SyringeDigits=(RenderStyle=STY_Alpha,TextureScale=0.300,PosX=0.875,PosY=0.950,Tints[0]=(B=64,G=64,R=255,A=255),Tints[1]=(B=64,G=64,R=255,A=255))

    HealthBarCutoffDist=1000
    HealthBarFullVisDist=350 // also max distance for enemy drawing

    WhiteAlphaColor=(R=255,G=255,B=255,A=255)

    Boxes(0)=Texture'KillingFloorHUD.HUD.Hud_Box_128x64'
    Boxes(1)=Texture'TSC_T.HUD.Hud_Box_128x64'
    TeamColors(0)=(R=255,G=64,B=64,A=255)
    TeamColors(1)=(R=90,G=153,B=198,A=255)
    TextColors(0)=(R=255,G=50,B=50,A=255)
    TextColors(1)=(R=75,G=139,B=198,A=255)
    PerkColors(0)=(R=200,G=200,B=200,A=255)
    PerkColors(1)=(R=255,G=255,B=127,A=255)
    PerkColors(2)=(R=0,G=225,B=0,A=255)
    PerkColors(3)=(R=0,G=125,B=255,A=255)
    PerkColors(4)=(R=178,G=0,B=255,A=255)
    PerkColors(5)=(R=160,G=64,B=0,A=255)
    PerkColors(6)=(R=160,G=0,B=0,A=255)


    HudStyles(0)="Classic HUD, old icons"
    HudStyles(1)="Classic HUD, new icons"
    HudStyles(2)="Cool HUD (center)"
    HudStyles(3)="Cool HUD (left)"
    HUDSTL_CLASSIC=0
    HUDSTL_MODERN=1
    HUDSTL_COOL=2
    HUDSTL_COOL_LEFT=3
    HudStyle=1

    BarStyles(0)="Classic Bars"
    BarStyles(1)="Modern Bars"
    BarStyles(2)="Modern Extended"
    BarStyles(3)="Cool Bars"
    BARSTL_CLASSIC=0
    BARSTL_MODERN=1
    BARSTL_MODERN_EX=2
    BARSTL_COOL=3
    BarStyle=1
    PlayerInfoScale=1.0
    PlayerInfoOffset=1.0

    CoolHudScale=2.0
    CoolHudAmmoOffsetX = 0.995
    CoolHudAmmoOffsetY = 0.95
    CoolHudAmmoScale=0.75
    CoolHealthFadeOutTime=10
    PerkStarsMax=30
    ScrnDrawPlayerInfoBase=ScrnDrawPlayerInfoClassic
    CoolBarBase=Texture'ScrnTex.HUD.BarBase'
    CoolBarOverlay=Texture'ScrnTex.HUD.BarOverlay'
    CoolBarSize=512
    CoolHealthBarTop=30
    CoolHealthBarHeight=350
    CoolPerkToBarSize=0.75
    CoolIconToBarSize=0.75
    CoolStarToBarSize=0.125
    CoolStarAngleRad=0.261799 // 15 degrees
    CoolPerkOffsetY=0.0
    CoolPerkLevelOffsetY=0.87
    HealthBarColor=(R=192,G=0,B=0,A=200)
    HealingBarColor=(R=255,G=128,B=128,A=200)
    OverchargeHealthColor=(R=255,G=0,B=255,A=200)
    FullHealthColor=(R=0,G=192,B=0,A=200)
    LowHealthColor=(R=210,G=50,B=0,A=200)
    FullHealingColor=(R=128,G=255,B=128,A=200)
    PoisonHealthColor=(R=196,G=206,B=0,A=200)
    SwitchDigitColors[0]=(R=255,G=200,B=0,A=200)
    SwitchDigitColors[1]=(R=255,G=0,B=0,A=200)
    ItemNotReadyColor=(R=128,G=128,B=128,A=200)
    ItemChargingColor=(R=192,G=96,B=96,A=200)
    ArmorBarColor=(R=0,G=0,B=200,A=200)
    BigArmorColor=(R=0,G=255,B=255,A=200)
    CoolHudColor=(R=255,G=255,B=255,A=255)
    CoolHudAmmoColor=(R=160,G=160,B=160,A=200)
    LowAmmoColor=(R=192,G=160,B=0,A=255)
    NoAmmoColor=(R=255,G=160,B=0,A=255)

    strBonusLevel="^Bonus Level^"
    XPLevelShowTime=30
    BonusLevelShowTime=2
    XPBonusFadeRate=500

    CoolPerkLevelDigits=(RenderStyle=STY_Alpha,DrawPivot=DP_MiddleMiddle,OffsetX=5,OffsetY=-2)
    CoolCashIcon=(WidgetTexture=Texture'ScrnTex.HUD.Hud_Pound_Symbol_BW',RenderStyle=STY_Alpha,DrawPivot=DP_UpperLeft,TextureCoords=(X2=64,Y2=64),TextureScale=0.25,PosX=0.00,PosY=0.004,Scale=1.0,Tints[0]=(B=255,G=255,R=255,A=200),Tints[1]=(B=255,G=255,R=255,A=200))
    CoolCashDigits=(RenderStyle=STY_Alpha,DrawPivot=DP_UpperLeft,TextureScale=0.5,PosX=0.03,PosY=0.005,Tints[0]=(B=160,G=160,R=160,A=200),Tints[1]=(B=160,G=160,R=160,A=200))

    PulseRate=450
    BlinkRate=512

    bShowMarks=true
    MarkIconSize=32
    MarkFont=5
    MarkIcon=TexOscillator'KFStoryGame_Tex.HUD.ObjArrow_osc'
    MaxMarks=10
    MarkLifeDefault=10.0
    MarkLifeNoTarget=5.0
    MarkLifePlayer=10.0
    MarkLifeLocation=20.0
    MarkColors[0]=(R=210,G=1,B=1,A=200)     // MARK_ENEMIES
    MarkColors[1]=(R=1,G=192,B=255,A=200)   // MARK_PLAYERS
    MarkColors[2]=(R=255,G=20,B=147,A=200)  // MARK_LOCATIONS
    MarkColors[3]=(R=1,G=192,B=1,A=200)     // MARK_ITEMS
    // defaultproperties do not support hex values!
    // MARK_ENEMIES
    MARK_ENEMY=0            // 0x00
    MARK_FLESHPOUND=1       // 0x01
    MARK_SCRAKE=2           // 0x02
    MARK_LASTZED=3          // 0x03
    MARK_BOSS=4             // 0x04
    // MARK_PLAYERS
    MARK_PLAYER=16          // 0x10
    MARK_MEDIC=17           // 0x11
    // MARK_LOCATIONS
    MARK_CAMP=32            // 0x20
    MARK_LOBBY=33           // 0x21
    MARK_DEBUGLOC=34        // 0x22
    // MARK_ITEMS
    MARK_AMMO=48            // 0x30
    MARK_WEAPON=49          // 0x31
    MARK_ARMOR=50           // 0x32
    MARK_HEALTH=51          // 0x33
    MARK_BASE=52            // 0x34
    MARK_TRADER=53          // 0x35
    MARK_DOOR=54            // 0x36
    strBaseMark="Base"
    strTraderMark="Trader"
    strDoorMark="Door"

    WaveCircleClockBG[0]=Material'KillingFloorHUD.HUD.Hud_Bio_Clock_Circle'
    WaveCircleClockBG[1]=Material'KillingFloorHUD.HUD.Hud_Bio_Clock_Circle'
    WaveCircleBG[0]=Material'KillingFloorHUD.HUD.Hud_Bio_Circle'
    WaveCircleBG[1]=Material'KillingFloorHUD.HUD.Hud_Bio_Circle'

    ObjBackground=Texture'KFStoryGame_Tex.HUD.Hud_Rectangel_W_Stroke_Neutral'
    ObjProgressBar=Texture'KFStoryGame_Tex.HUD.Hud_Rectangle_W_Stroke_Fill'
    ObjStrike=Texture'KFStoryGame_Tex.HUD.Objective_Strikethrough'
    HintDesiredAspectRatio=30
}
