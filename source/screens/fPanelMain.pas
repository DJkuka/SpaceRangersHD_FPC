unit fPanelMain;

{$I GameOptions.inc}

interface

uses
  Classes,
  EC_Struct,
  GI_Frame,
  GI_GraphButton,
  GI_Image,
  GI_Label,
  GI_MessageLoop,
  GI_Panel,
  GI_PanelScrollBar,
  Types;

type

  TMessageLoopGIWithMainPanel = class;

  TfPanelMain = class;

  TfPanelMain = class(TObjectEx)
    Screen: TMessageLoopGI;
    Panel: TObjectGI;
    StatusTimer: PCallbackTimerGI;
    MessagePulseTimer: PCallbackTimerGI;
    MessageSlideTimer: PCallbackTimerGI;
    HelpLabel: TLabelGI;
    DisplayedShipId: Cardinal;
    DisplayedPlanetId: Cardinal;
    MessagePanel: TPanelGI;
    MessageMirrorPanel: TPanelScrollBarGI;
    MessageMirrorFrame: TFrameGI;
    MessageMirrorTitle: TLabelGI;
    MessageMirrorScaleLabel: TLabelGI;
    MessageMirrorScaleDownButton: TGraphButtonGI;
    MessageMirrorScaleUpButton: TGraphButtonGI;
    MessageMirrorIconSpacer: TObjectGI;
    MessageMirrorScalePercent: Integer;
    BackgroundImage: TImageGI;
    ShipButton: TGraphButtonGI;
    GalaxyButton: TGraphButtonGI;
    QuestButton: TGraphButtonGI;
    EndTurnButton: TGraphButtonGI;
    MenuButton: TGraphButtonGI;
    DateLabel: TLabelGI;
    DateNextImage: TImageGI;
    NextDateLabel: TLabelGI;
    NavigationLocked: Boolean;
    MessagePulseStep: Integer;
    MessageSlideDirection: Integer;
    MessagePanelRestTop: Integer;
    MessagePanelHiddenTop: Integer;
    DisplayedTurn: Integer;
    DateSlideProgress: Single;
    TargetTurn: Integer;
    DateTimer: PCallbackTimerGI;
    DateTimerIntervalMs: Integer;
    AuxiliaryItems: TList;
    MoneyWarningActive: Boolean;
    MoneyWarningTicks: Integer;
    MoneyWarningTimer: PCallbackTimerGI;
    CargoWarningActive: Boolean;
    CargoWarningTicks: Integer;
    CargoWarningTimer: PCallbackTimerGI;
    constructor Create;
    destructor Destroy; override;
    procedure InitializeLayout(Screen: TMessageLoopGI);
    procedure FinalizeLayout;
    function ContentLayoutHeight: Integer;
    function ContentBounds: TRect;
    procedure FitContent(Control: TObjectGI);
    function VerticalContentOffset: Integer;
    procedure OnOpen;
    procedure OnClose;
    procedure Show;
    procedure Hide;
    procedure RefreshMoneyAndCargo;
    procedure RefreshDate;
    procedure SetDateRange(FirstTurn: Integer; LastTurn: Integer);
    procedure StartDateAnimation(IntervalMs: Integer);
    procedure AdvanceDateAnimation(Timer: PCallbackTimerGI; UserData: PtrInt);
    procedure EndTurnClicked(Sender: TObjectGI);
    procedure ShipClicked(Sender: TObjectGI);
    procedure QuestClicked(Sender: TObjectGI);
    procedure GalaxyClicked(Sender: TObjectGI);
    procedure JournalClicked(Sender: TObjectGI);
    procedure MenuClicked(Sender: TObjectGI);
    procedure TryAutoTurnSave;
    procedure QuickSave;
    procedure QuickLoad(SlotIndex: Integer);
    procedure RefreshStatusTimer(Timer: PCallbackTimerGI; UserData: PtrInt);
    procedure PulseUnreadMessages(Timer: PCallbackTimerGI; UserData: PtrInt);
    procedure RefreshEndTurnButton;
    procedure DisableNavigationButtons;
    procedure EnableNavigationButtons;
    procedure RebuildMessageButtons(SkipLock: Boolean);
    procedure ClearMessageButtons;
    function IsMessageMirrorEnabled: Boolean;
    procedure EnsureMessageMirrorPanel;
    procedure ClearMessageMirror;
    procedure FinalizeMessageMirror;
    procedure RebuildMessageMirror(SkipLock: Boolean);
    procedure MessageMirrorScaleDownClicked(Sender: TObjectGI);
    procedure MessageMirrorScaleUpClicked(Sender: TObjectGI);
    procedure UpdateMessageMirrorPosition;
    function RemoveDismissibleMessages(Key: WideString): Boolean;
    procedure MessageMouseEnter(Sender: TObjectGI);
    procedure MessageMouseLeave(Sender: TObjectGI);
    procedure DeleteMessage(Sender: TObjectGI; KeyState: Cardinal; Point: TPoint; SkipLock: Boolean);
    procedure MessageRightButtonDown(Sender: TObjectGI; KeyState: Cardinal; Point: TPoint);
    procedure AdvanceMessageDeletion(Sender: TObjectGI);
    procedure FinishMessageDeletion(Sender: TObjectGI);
    procedure SlideMessagesIn;
    procedure SlideMessagesOut;
    procedure AdvanceMessageSlide(Timer: PCallbackTimerGI; UserData: PtrInt);
    procedure MessageClicked(Sender: TObjectGI);
    procedure PlayUnreadMessageSounds;
    procedure FlashMoneyWarning;
    procedure AdvanceMoneyWarning(Timer: PCallbackTimerGI; UserData: PtrInt);
    procedure FlashCargoWarning;
    procedure AdvanceCargoWarning(Timer: PCallbackTimerGI; UserData: PtrInt);
    procedure ShowControlHelp(Sender: TObjectGI; Visible: Boolean);
    procedure ShowHelpText(Text: WideString; Visible: Boolean);
    procedure ProcessKeyDown(Key: Cardinal);
    procedure PostMouseMove;
  end;

  TMessageLoopGIWithMainPanel = class(TMessageLoopGI)
    MainPanel: TfPanelMain;
    constructor Create;
    destructor Destroy; override;
  end;

var

  CurrentDateColor: Cardinal;

  AdvancingDateColor: Cardinal;

implementation

uses
  GameDiagnostics,
  Math,
  GameWindow,
  GI_GI,
  aMyFunction,
  aGalaxy,
  aScript,
  aPlayer,
  Globals,
  GlobalsV,
  GR_Main,
  SysUtils,
  ThreadCalc,
  aCalc,
  fStarMap,
  GI_Window,
  GI_GAI,
  GI_Main,
  GR_gi,
  GameInput,
  fPanelLoad,
  fShip2,
  fRating2,
  fGalaxy2,
  fJournal,
  fSaveManager,
  GI_MessageBox,
  aConst,
  EC_Str,
  aPlanet,
  aGalaxyStruct,
  aGalaxyEvent,
  aSaveLoad,
  aEFilm,
  aShip;

constructor TfPanelMain.Create;
begin
  inherited Create;
  NavigationLocked := False;
  MessageMirrorPanel := nil;
  MessageMirrorFrame := nil;
  MessageMirrorTitle := nil;
  MessageMirrorScaleLabel := nil;
  MessageMirrorScaleDownButton := nil;
  MessageMirrorScaleUpButton := nil;
  MessageMirrorIconSpacer := nil;
  MessageMirrorScalePercent := 125;
  AuxiliaryItems := TList.Create;
end;

destructor TfPanelMain.Destroy;
begin
  AuxiliaryItems.Free;
  inherited Destroy;
end;

procedure TfPanelMain.InitializeLayout(Screen: TMessageLoopGI);
var
  LayoutSize: TPoint;
  LayoutWidth, LayoutHeight, ExtraWidth, ExtraHeight, Query: Integer;
  ImagePath: WideString;
begin
  Self.Screen := Screen;
  Panel := Screen.GetByName('PanelMain');
  LayoutSize := GetMobileHudLayoutSize;
  LayoutWidth := LayoutSize.X;
  LayoutHeight := LayoutSize.Y;
  ExtraWidth := LayoutWidth - 1024;
  ExtraHeight := LayoutHeight - 768;
  Panel.DisplayScale := Min(GameScreenWidth / LayoutWidth, GameScreenHeight / LayoutHeight);
  LogGameMessage(gllDebug, 'ui', 'Initializing layout fPanelMain');
  with Panel do
  begin
    SetSize(Classes.Point(LayoutWidth, LayoutHeight));
    with FindByNameRecursive('PM_PanelMsg') do
    begin
      SetSize(Classes.Point(ClientSize.X + ExtraWidth, ClientSize.Y));
      SetPosition(Classes.Point(LocalPosition.X, LocalPosition.Y + ExtraHeight));
    end;
    with FindByNameRecursive('PM_WinMsg') do
    begin
      SetSize(Classes.Point(ClientSize.X + ExtraWidth, ClientSize.Y));
      SetPosition(Classes.Point(LocalPosition.X, LocalPosition.Y + ExtraHeight));
    end;
    with FindByNameRecursive('PM_Ship').Parent do
    begin
      SetSize(Classes.Point(LayoutWidth, ClientSize.Y));
      SetPosition(Classes.Point(LocalPosition.X, LocalPosition.Y + ExtraHeight));
      with FindByNameRecursive('PM_ImageBG') as TImageGI do
      begin
        SetPosition(Classes.Point(0, 0));
        SetSize(Classes.Point(LayoutWidth, ClientSize.Y));
      end;
      with FindByNameRecursive('PM_Ship') do
        SetPosition(Classes.Point(LocalPosition.X + ExtraWidth, LocalPosition.Y));
      with FindByNameRecursive('PM_Gal') do
        SetPosition(Classes.Point(LocalPosition.X + ExtraWidth, LocalPosition.Y));
      with FindByNameRecursive('PM_Quest') do
        SetPosition(Classes.Point(LocalPosition.X + ExtraWidth, LocalPosition.Y));
      with FindByNameRecursive('PM_EndTurn') as TGraphButtonGI do
        if GiResourceVariant = 2 then
          SetPosition(Classes.Point(899 + ExtraWidth, 33))
        else
          SetPosition(Classes.Point(702 + ExtraWidth, 25));
      with FindByNameRecursive('PM_Break') as TGraphButtonGI do
        if GiResourceVariant = 2 then
          SetPosition(Classes.Point(899 + ExtraWidth, 33))
        else
          SetPosition(Classes.Point(702 + ExtraWidth, 25));
      with FindByNameRecursive('PM_Logo') do
        if GiResourceVariant = 2 then
          SetPosition(Classes.Point(0, 42))
        else
          SetPosition(Classes.Point(3, 32));
      with FindByNameRecursive('PM_WarningSpace') do
        SetPosition(Classes.Point(LocalPosition.X + ExtraWidth, LocalPosition.Y));
      with FindByNameRecursive('PM_WarningMoney') do
        SetPosition(Classes.Point(LocalPosition.X + ExtraWidth, LocalPosition.Y));
      with FindByNameRecursive('PM_Money') do
        SetPosition(Classes.Point(LocalPosition.X + ExtraWidth, LocalPosition.Y));
      with FindByNameRecursive('PM_FreeSpace') do
        SetPosition(Classes.Point(LocalPosition.X + ExtraWidth, LocalPosition.Y));
      with FindByNameRecursive('PM_Help') do
        SetSize(Classes.Point(ClientSize.X + ExtraWidth, ClientSize.Y));
      with FindByNameRecursive('PM_PanelDate') do
        SetPosition(Classes.Point(LocalPosition.X + ExtraWidth, LocalPosition.Y));
    end;
  end;
  MessagePanel := Self.Screen.GetByName('PM_PanelMsg') as TPanelGI;
  MessagePanelRestTop := MessagePanel.LocalPosition.Y;
  MessagePanelHiddenTop := LayoutHeight - 5;
  MessageMirrorPanel := nil;
  EnsureMessageMirrorPanel;
  HelpLabel := Self.Screen.GetByName('PM_Help') as TLabelGI;
  BackgroundImage := Self.Screen.GetByName('PM_ImageBG') as TImageGI;
  if (LayoutWidth <> GameScreenWidth) or (LayoutHeight <> GameScreenHeight) then
  begin
    // The enlarged HUD must not share its resized background with full panels.
    ImagePath := BackgroundImage.GetImagePath;
    Query := Pos('?', ImagePath);
    if Query > 0 then
      SetLength(ImagePath, Query - 1);
    BackgroundImage.SetImagePath(ImagePath + '?mobile-hud=' + IntToStr(LayoutWidth) + ',' + IntToStr(LayoutHeight));
  end;
  ShipButton := Self.Screen.GetByName('PM_Ship') as TGraphButtonGI;
  GalaxyButton := Self.Screen.GetByName('PM_Gal') as TGraphButtonGI;
  QuestButton := Self.Screen.GetByName('PM_Quest') as TGraphButtonGI;
  EndTurnButton := Self.Screen.GetByName('PM_EndTurn') as TGraphButtonGI;
  MenuButton := Self.Screen.GetByName('PM_Logo') as TGraphButtonGI;
  (Self.Screen.GetByName('PM_EndTurn') as TGraphButtonGI).UpCallback := EndTurnClicked;
  ShipButton.UpCallback := ShipClicked;
  QuestButton.UpCallback := QuestClicked;
  GalaxyButton.UpCallback := GalaxyClicked;
  MenuButton.UpCallback := MenuClicked;
  DateLabel := Self.Screen.GetByName('PM_Date') as TLabelGI;
  DateNextImage := Self.Screen.GetByName('PM_DateNextImage') as TImageGI;
  NextDateLabel := Self.Screen.GetByName('PM_DateNew') as TLabelGI;
  Self.Screen.SetHelpCallback(ShowControlHelp);
  CurrentDateColor := GetStyleColorGI('PanelMain.TextColor', 200, 240, 255);
  AdvancingDateColor := GetStyleColorGI('PanelMain.DateTransitionColor', 6, 166, 198);
  // Apply the optional HUD scale only after the stock responsive layout has
  // established the final container sizes and child positions.
  FinalizeLayout;
end;

procedure TfPanelMain.FinalizeLayout;
var
  Delta: TPoint;
  ScaleFactor: Single;

  procedure ApplyScaleAroundBottomCenter(Control: TObjectGI);
  var
    AbsolutePosition, ScreenPosition: TPoint;
    OldScale, NewScale: Single;
  begin
    if (Control = nil) or (Control.Parent = nil) or (ScaleFactor = 1) then
      Exit;
    AbsolutePosition := Control.AbsolutePosition;
    OldScale := Control.GetDisplayScale;
    NewScale := OldScale * ScaleFactor;
    // PlaceControlAtScreen accounts for the complete inherited transform.
    // Preserve the original bottom-centre in game-screen coordinates.
    ScreenPosition := Classes.Point(
        Round((AbsolutePosition.X + Control.ClientSize.X / 2) * OldScale
            - Control.ClientSize.X / 2 * NewScale),
        Round((AbsolutePosition.Y + Control.ClientSize.Y) * OldScale
            - Control.ClientSize.Y * NewScale)
    );
    PlaceControlAtScreen(Control, ScreenPosition, NewScale);
  end;

  procedure ScaleMainBarAndCompressMiddle(Control: TObjectGI);
  var
    Child, NextChild: TObjectGI;
    AbsolutePosition, ScreenPosition: TPoint;
    OriginalWidth, NewWidth, BarHeight, CutWidth: Integer;
    OldScale, NewScale: Single;
  begin
    if (Control = nil) or (Control.Parent = nil) or (ScaleFactor = 1) then
      Exit;
    Screen.RootUiObject.UpdateAbsolutePosition;
    AbsolutePosition := Control.AbsolutePosition;
    OriginalWidth := Control.ClientSize.X;
    BarHeight := Control.ClientSize.Y;
    if OriginalWidth <= 0 then
      Exit;

    // The complete bar subtree grows by ScaleFactor. Reduce its logical width
    // by the inverse factor and move only right-hand elements left by the
    // removed middle width. The displayed outer width stays unchanged.
    NewWidth := Max(1, Round(OriginalWidth / ScaleFactor));
    CutWidth := OriginalWidth - NewWidth;
    Child := Control.FirstChild;
    while Child <> nil do
    begin
      NextChild := Child.NextSibling;
      if Child.ControlName = 'PM_ImageBG' then
        Child.SetSize(Classes.Point(NewWidth, Child.ClientSize.Y))
      else if Child.ControlName = 'PM_Help' then
        Child.SetSize(Classes.Point(NewWidth, Child.ClientSize.Y))
      else if (Child.LocalPosition.X + Child.ClientSize.X div 2) >= (OriginalWidth div 2) then
        Child.SetPosition(Classes.Point(Child.LocalPosition.X - CutWidth, Child.LocalPosition.Y));
      Child := NextChild;
    end;
    Control.SetSize(Classes.Point(NewWidth, BarHeight));

    OldScale := Control.GetDisplayScale;
    NewScale := OldScale * ScaleFactor;
    // Keep the left and bottom edges fixed after changing the inherited scale.
    ScreenPosition := Classes.Point(
        Round(AbsolutePosition.X * OldScale),
        Round((AbsolutePosition.Y + BarHeight) * OldScale - BarHeight * NewScale)
    );
    PlaceControlAtScreen(Control, ScreenPosition, NewScale);
  end;

  procedure AlignBarPart(const Name: WideString; RightAligned: Boolean);
  var
    Control: TObjectGI;
  begin
    Control := Screen.FindControlByPath(Name);
    if Control = nil then
      Exit;
    // Planet/station navigation and transaction labels are siblings of the
    // common bar in the original layouts. Keep their depth and callbacks.
    Control.DisplayScale := Panel.DisplayScale;
    if RightAligned then
      Control.SetPosition(Classes.Point(Control.LocalPosition.X + Delta.X, Control.LocalPosition.Y + Delta.Y))
    else
      Control.SetPosition(Classes.Point(Control.LocalPosition.X, Control.LocalPosition.Y + Delta.Y));
    ApplyScaleAroundBottomCenter(Control);
  end;

begin
  ScaleFactor := EnsureRange(HudBarScalePercent, MinHudBarScalePercent, MaxHudBarScalePercent) / 100.0;
  Screen.RootUiObject.UpdateAbsolutePosition;
  if Panel.DisplayScale <> 1 then
  begin
    Panel.SetPosition(Classes.Point(-Panel.Parent.AbsolutePosition.X, -Panel.Parent.AbsolutePosition.Y));
    Screen.RootUiObject.UpdateAbsolutePosition;
  end;
  Delta := Classes.Point(Panel.ClientSize.X - GameScreenWidth, Panel.ClientSize.Y - GameScreenHeight);

  // Scale the artwork and controls while compressing the unused centre:
  // left-side controls grow from the left edge; right-side controls grow inward.
  ScaleMainBarAndCompressMiddle(ShipButton.Parent);

  // Message icons are dynamic; their button subtrees are scaled when rebuilt.
  AlignBarPart('PanelPlanet', True);
  AlignBarPart('PanelPlanetNO', True);
  AlignBarPart('PanelRuins', True);
  AlignBarPart('ADD_WarningSpace', True);
  AlignBarPart('ADD_WarningMoney', True);
  AlignBarPart('ADD_Space', True);
  AlignBarPart('ADD_Money', True);
  AlignBarPart('GS_Help', False);
  Screen.RootUiObject.UpdateAbsolutePosition;
  Screen.RootUiObject.UpdateSubtreeHitBounds;
end;

function TfPanelMain.ContentLayoutHeight: Integer;
begin
  Result := GameScreenHeight - Round(ShipButton.Parent.ClientSize.Y * (ShipButton.Parent.GetDisplayScale - 1));
end;

function TfPanelMain.ContentBounds: TRect;
begin
  Result := Classes.Rect(0, 0, GameScreenWidth, ContentLayoutHeight - ShipButton.Parent.ClientSize.Y);
end;

procedure TfPanelMain.FitContent(Control: TObjectGI);
var
  Bounds: TRect;
begin
  Bounds := ContentBounds;
  InflateRect(Bounds, -10, -10);
  FitMobileControl(Control, Bounds, 1.5);
end;

function TfPanelMain.VerticalContentOffset: Integer;
begin
  // Keep the original centered layout, reserving the additional height taken
  // by the shared mobile bar. Content moves; its artwork and hitboxes keep scale.
  Result := (ContentLayoutHeight - 768) div 2;
end;

procedure TfPanelMain.OnOpen;
begin
  NavigationLocked := False;
  if MessageSlideTimer <> nil then
  begin
    Screen.CancelCallbackTimer(MessageSlideTimer);
    MessageSlideTimer := nil;
  end;
  if MessagePulseTimer <> nil then
  begin
    Screen.CancelCallbackTimer(MessagePulseTimer);
    MessagePulseTimer := nil;
  end;
  if StatusTimer <> nil then
  begin
    Screen.CancelCallbackTimer(StatusTimer);
    StatusTimer := nil;
  end;
  if DateTimer <> nil then
  begin
    Screen.CancelCallbackTimer(DateTimer);
    DateTimer := nil;
  end;
  StatusTimer := Screen.ScheduleCallbackTimer(200, 200, RefreshStatusTimer);
  MessagePanel.SetPosition(Classes.Point(MessagePanel.LocalPosition.X, MessagePanelRestTop));
  // Mod selection can change after the main HUD was first constructed.
  // Create the mirror lazily as well as during initial layout.
  EnsureMessageMirrorPanel;
  if MessageMirrorPanel <> nil then
    RebuildMessageMirror(False);
  Screen.GetByName('PM_Help').SetActive(False);
  EnableNavigationButtons;
  DisplayedShipId := 0;
  DisplayedPlanetId := 0;
  DisplayedTurn := Galaxy.CurrentTurn;
  DateSlideProgress := 1;
  TargetTurn := Galaxy.CurrentTurn;
  AuxiliaryItems.Clear;
  CargoWarningActive := False;
  MoneyWarningActive := False;
  RefreshMoneyAndCargo;
end;

procedure TfPanelMain.OnClose;
begin
  NavigationLocked := False;
  if MessageMirrorPanel <> nil then
    MessageMirrorPanel.SetActive(False);
  if StatusTimer <> nil then
  begin
    Screen.CancelCallbackTimer(StatusTimer);
    StatusTimer := nil;
  end;
  if MessagePulseTimer <> nil then
  begin
    Screen.CancelCallbackTimer(MessagePulseTimer);
    MessagePulseTimer := nil;
  end;
  if MessageSlideTimer <> nil then
  begin
    Screen.CancelCallbackTimer(MessageSlideTimer);
    MessageSlideTimer := nil;
  end;
  if DateTimer <> nil then
  begin
    Screen.CancelCallbackTimer(DateTimer);
    DateTimer := nil;
  end;
  if CargoWarningTimer <> nil then
  begin
    Screen.CancelCallbackTimer(CargoWarningTimer);
    CargoWarningTimer := nil;
  end;
  if MoneyWarningTimer <> nil then
  begin
    Screen.CancelCallbackTimer(MoneyWarningTimer);
    MoneyWarningTimer := nil;
  end;
  AuxiliaryItems.Clear;
end;

procedure TfPanelMain.Show;
begin
  Screen.GetByName('PanelMain').SetActive(True);
  Screen.GetByName('PM_Help').SetActive(False);
  EnableNavigationButtons;
end;

procedure TfPanelMain.Hide;
begin
  Screen.GetByName('PanelMain').SetActive(False);
end;

procedure TfPanelMain.RefreshMoneyAndCargo;
var
  FreeSpace: Integer;
begin
  if (CurrentScreenId <> screenStarMap) or (StarMapScreen.Mode = smmOrders) then
  begin
    TargetTurn := Galaxy.CurrentTurn;
    if (DisplayedTurn < TargetTurn) and (DateSlideProgress >= 1) then
      DateSlideProgress := 0;
    RefreshDate;
  end;
  if GetPlayer <> nil then
  begin
    if MoneyWarningActive and ((MoneyWarningTicks and 1) = 0) then
    begin
      Screen.GetByName('PM_WarningMoney').SetActive(True);
      (Screen.GetByName('PM_Money') as TLabelGI).SetTextColor(CurrentPixelFormat.PackRgbBytes(255, 128, 61));
    end
    else
    begin
      Screen.GetByName('PM_WarningMoney').SetActive(False);
      (Screen.GetByName('PM_Money') as TLabelGI).SetTextColor(CurrentDateColor);
    end;
    (Screen.GetByName('PM_Money') as TLabelGI).SetText(WideString(IntToStr(GetPlayer.Money)));
    FreeSpace := GetPlayer.GetCargoFreeSpace;
    if (CargoWarningActive and ((CargoWarningTicks and 1) = 0)) or ((FreeSpace < 0) and not CargoWarningActive) then
    begin
      Screen.GetByName('PM_WarningSpace').SetActive(True);
      (Screen.GetByName('PM_FreeSpace') as TLabelGI).SetTextColor(CurrentPixelFormat.PackRgbBytes(255, 128, 61));
    end
    else
    begin
      Screen.GetByName('PM_WarningSpace').SetActive(False);
      (Screen.GetByName('PM_FreeSpace') as TLabelGI).SetTextColor(CurrentDateColor);
    end;
    (Screen.GetByName('PM_FreeSpace') as TLabelGI).SetText(WideString(IntToStr(FreeSpace)));
  end
  else
  begin
    (Screen.GetByName('PM_Money') as TLabelGI).SetText('');
    (Screen.GetByName('PM_FreeSpace') as TLabelGI).SetText('');
  end;
end;

procedure TfPanelMain.RefreshDate;
var
  X: Integer;
begin
  DateLabel.SetText(Galaxy.FormatTurnDate(DisplayedTurn));
  if DisplayedTurn < TargetTurn then
    NextDateLabel.SetText(Galaxy.FormatTurnDate(DisplayedTurn + 1))
  else
    NextDateLabel.SetText(Galaxy.FormatTurnDate(DisplayedTurn));
  X := -Round((DateLabel.ClientSize.X + DateNextImage.ClientSize.X) * DateSlideProgress);
  DateLabel.SetPosition(Classes.Point(X, 0));
  DateNextImage.SetPosition(Classes.Point(X + DateLabel.ClientSize.X, DateNextImage.LocalPosition.Y));
  NextDateLabel.SetPosition(Classes.Point(X + DateLabel.ClientSize.X + DateNextImage.ClientSize.X, 0));
  if (DisplayedTurn >= TargetTurn) or ((DisplayedTurn >= TargetTurn - 1) and (DateSlideProgress >= 1)) then
  begin
    DateLabel.SetTextColor(CurrentDateColor);
    NextDateLabel.SetTextColor(CurrentDateColor);
  end
  else
  begin
    DateLabel.SetTextColor(AdvancingDateColor);
    NextDateLabel.SetTextColor(AdvancingDateColor);
  end;
end;

procedure TfPanelMain.SetDateRange(FirstTurn, LastTurn: Integer);
begin
  DisplayedTurn := FirstTurn;
  TargetTurn := LastTurn;
  if DisplayedTurn > TargetTurn then
    DisplayedTurn := TargetTurn;
  if DisplayedTurn <> TargetTurn then
    DateSlideProgress := 0
  else
    DateSlideProgress := 1;
  RefreshDate;
end;

procedure TfPanelMain.StartDateAnimation(IntervalMs: Integer);
begin
  if (DisplayedTurn < TargetTurn) and ((DisplayedTurn < TargetTurn - 1) or (DateSlideProgress < 1)) then
  begin
    if DateTimer <> nil then
    begin
      Screen.CancelCallbackTimer(DateTimer);
      DateTimer := nil;
    end;
    DateTimerIntervalMs := IntervalMs;
    DateTimer := Screen.ScheduleCallbackTimer(IntervalMs, IntervalMs, AdvanceDateAnimation);
  end;
end;

procedure TfPanelMain.AdvanceDateAnimation(Timer: PCallbackTimerGI; UserData: PtrInt);
begin
  DateSlideProgress := (TargetTurn - DisplayedTurn) * 0.01 * (TargetTurn - DisplayedTurn) + DateSlideProgress;
  if DateSlideProgress >= 1 then
  begin
    Inc(DisplayedTurn);
    if TargetTurn - DisplayedTurn > 300 then
      DisplayedTurn := TargetTurn - 10;
    if DisplayedTurn >= TargetTurn then
    begin
      DateSlideProgress := 1;
      if DateTimer <> nil then
      begin
        Screen.CancelCallbackTimer(DateTimer);
        DateTimer := nil;
        StartScriptRequestThread;
      end;
    end
    else
      DateSlideProgress := 0;
  end;
  RefreshDate;
end;

procedure TfPanelMain.EndTurnClicked(Sender: TObjectGI);
var
  Event: TGalaxyEvent;
begin
  if (ActiveLoadPanel <> nil) and ActiveLoadPanel.IsAnimatingShutters then
    Exit;
  if NavigationLocked then
    Exit;
  if HasPendingScriptRequests then
    Exit;
  if GetPlayer = nil then
    Exit;
  if (GetPlayer.CurrentPlanet <> nil) and (GetPlayer.CurrentPlanet.OwnerId = oiDominator) then
    Exit;
  if GetPlayer.QueuedTravelTarget <> nil then
    Exit;
  if GetPlayer.RuinsMode <> 0 then
    Exit;
  if Screen.ParentLoop <> nil then
    Exit;
  if (GetPlayer <> nil)
      and (GetPlayer.CurrentPlanet <> nil)
      and (GetPlayer.CurrentPlanet.GetRelationLevelToShip(GetPlayer) = rlHostile) then
  begin
    if Screen <> GovernmentScreen then
    begin
      RequestedScreenId := screenGovernment;
      Screen.RequestClose(1);
    end;
    Exit;
  end;
  if not IsTurnCalculationRunningUI then
  begin
    TryAutoTurnSave;
    SoundManager.PlaySound('Sound.Turn');
    PruneExpiredPersistentPlayerMessages;
    CalculatePlayerStarTurnAndWait;
    if ExitScreenLoop then
      Exit;
    if GetPlayer <> nil then
    begin
      Inc(Galaxy.CurrentTurn);
      RefreshEndTurnButton;
      StartDateAnimation(10);
      Dec(Galaxy.CurrentTurn);
      CalculateGalaxyTurnAndWait;
    end;
  end;
  if (GetPlayer = nil) or ((GetPlayer.CurrentPlanet <> nil) and (GetPlayer.CurrentPlanet.OwnerId = oiDominator)) then
  begin
    Event := AddGalaxyEvent('PlayerDeath');
    Event.AddTextData('PlanetCaptured');
    GameEndReason := gerPlayerDeath;
    RequestedScreenId := screenGameEnd;
    Screen.RequestClose(1);
  end
  else
  begin
    PostMouseMoveMessage;
    if (GetPlayer.PendingDockDialogue > 0) and (GetPlayer.DockedTo <> nil) then
    begin
      RequestedScreenId := screenRuinsTalk;
      TMessageLoopGI(RegisteredScreens[CurrentScreenId]).RequestClose(1);
    end
    else if (GetPlayer.PendingDockDialogue > 0)
        and (GetPlayer.CurrentPlanet <> nil)
        and (GetPlayer.CurrentPlanet.OwnerId <> oiUninhabited) then
    begin
      RequestedScreenId := screenGovernment;
      TMessageLoopGI(RegisteredScreens[CurrentScreenId]).RequestClose(1);
    end;
  end;
end;

procedure TfPanelMain.ShipClicked(Sender: TObjectGI);
var
  Changed: Boolean;
begin
  if (ActiveLoadPanel <> nil) and ActiveLoadPanel.IsAnimatingShutters then
    Exit;
  if NavigationLocked then
    Exit;
  if HasPendingScriptRequests then
    Exit;
  if (Screen.ParentLoop <> nil) and (Sender = nil) then
    Exit;
  if Screen.ExitCode <> 0 then
    Exit;
  Screen.GetByName('PM_WinMsg').SetActive(False);
  Screen.SetCursorActive(False);
  Screen.Present;
  CaptureScreenBackground(True);
  Screen.SetCursorActive(True);
  Changed := False;
  ShipScreen.PlayTransitionSounds := True;
  Galaxy.CheckIntegrityChecksum(109);
  while True do
  begin
    ClearMessageButtons;
    RunShipEquipment(Screen);
    RebuildMessageButtons(False);
    PostMouseMove;
    if ShipScreen.ShipStateChanged then
      Changed := True;
    RefreshMoneyAndCargo;
    RebuildMessageButtons(False);
    if not ShipScreen.ReopenRequested then
      Break;
    Screen.SetCursorActive(False);
    FullFrameRedrawRequested := True;
    Screen.InvalidateViewport;
    Screen.DrawQueuedUpdateRects;
    CaptureScreenBackground(True);
    Screen.SetCursorActive(True);
  end;
  Galaxy.PrimeIntegrityChecksum(110);
  ShipScreen.ShipStateChanged := Changed;
  if GetPlayer.IsOnPlanet and (Screen <> GovernmentScreen) then
    if GetPlayer.CurrentPlanet.GetRelationLevelToShip(GetPlayer) = rlHostile then
    begin
      RequestedScreenId := screenGovernment;
      Screen.RequestClose(1);
    end;
end;

procedure TfPanelMain.QuestClicked(Sender: TObjectGI);
begin
  if (ActiveLoadPanel <> nil) and ActiveLoadPanel.IsAnimatingShutters then
    Exit;
  if NavigationLocked then
    Exit;
  if HasPendingScriptRequests then
    Exit;
  if Screen.ExitCode <> 0 then
    Exit;
  if (Screen.ParentLoop <> nil) and (Sender = nil) then
    Exit;
  Screen.GetByName('PM_WinMsg').SetActive(False);
  Screen.SetCursorActive(False);
  Screen.Present;
  CaptureScreenBackground(True);
  Screen.SetCursorActive(True);
  Galaxy.CheckIntegrityChecksum(107);
  ClearMessageButtons;
  ShowRangerRating(Screen);
  RebuildMessageButtons(False);
  PostMouseMove;
  Galaxy.PrimeIntegrityChecksum(108);
end;

procedure TfPanelMain.GalaxyClicked(Sender: TObjectGI);
begin
  if (ActiveLoadPanel <> nil) and ActiveLoadPanel.IsAnimatingShutters then
    Exit;
  if NavigationLocked then
    Exit;
  if HasPendingScriptRequests then
    Exit;
  if (Screen.ParentLoop <> nil) and (Sender = nil) then
    Exit;
  if Screen.ExitCode <> 0 then
    Exit;
  Screen.GetByName('PM_WinMsg').SetActive(False);
  Screen.SetCursorActive(False);
  Screen.Present;
  CaptureScreenBackground(True);
  Screen.SetCursorActive(True);
  GalaxyScreen.ViewMode := 1;
  Galaxy.CheckIntegrityChecksum(140);
  ClearMessageButtons;
  RunGalaxyMap(Screen);
  RebuildMessageButtons(False);
  PostMouseMove;
  Galaxy.PrimeIntegrityChecksum(141);
end;

procedure TfPanelMain.JournalClicked(Sender: TObjectGI);
begin
  if (ActiveLoadPanel <> nil) and ActiveLoadPanel.IsAnimatingShutters then
    Exit;
  if NavigationLocked then
    Exit;
  if HasPendingScriptRequests then
    Exit;
  if Screen.ExitCode <> 0 then
    Exit;
  if (Screen.ParentLoop <> nil) and (Sender = nil) then
    Exit;
  Screen.GetByName('PM_WinMsg').SetActive(False);
  Screen.SetCursorActive(False);
  Screen.Present;
  CaptureScreenBackground(True);
  Screen.SetCursorActive(True);
  Galaxy.CheckIntegrityChecksum(102);
  ClearMessageButtons;
  RunJournal(Screen);
  RebuildMessageButtons(False);
  PostMouseMove;
  Galaxy.PrimeIntegrityChecksum(103);
end;

procedure TfPanelMain.MenuClicked(Sender: TObjectGI);
begin
  if (ActiveLoadPanel <> nil) and ActiveLoadPanel.IsAnimatingShutters then
    Exit;
  if NavigationLocked then
    Exit;
  if HasPendingScriptRequests then
    Exit;
  if Screen.ParentLoop <> nil then
    Exit;
  Screen.SetCursorActive(False);
  Screen.Present;
  CaptureScreenBackground(True);
  CaptureSavePreview;
  Galaxy.CheckIntegrityChecksum(98);
  CaptureGalaxyPreview(Screen);
  Galaxy.PrimeIntegrityChecksum(99);
  Screen.SetCursorActive(True);
  GameMenuReturnScreenId := FormToId(Screen);
  RequestedScreenId := screenGameMenu;
  Screen.RequestClose(1);
end;

procedure TfPanelMain.TryAutoTurnSave;
begin
  if (ActiveLoadPanel <> nil) and ActiveLoadPanel.IsAnimatingShutters then
    Exit;
  if NavigationLocked then
    Exit;
  if HasPendingScriptRequests then
    Exit;
  if Galaxy.IronWill then
    Exit;
  if TurnSaveStep = 0 then
    Exit;
  if (Galaxy.CurrentTurn mod TurnSaveStep) <> 0 then
    Exit;
  if Galaxy.SpecialSimulationMode <> 0 then
    Exit;
  Screen.SetCursorActive(False);
  Screen.Present;
  CaptureSavePreview;
  CaptureGalaxyPreview(Screen);
  Screen.SetCursorActive(False);
  SaveManagerReturnScreenId := FormToId(Screen);
  SaveGameToFile(SaveManagerScreen.GetTurnSavePath, 'TurnSave');
  Screen.SetCursorActive(True);
end;

procedure TfPanelMain.QuickSave;
begin
  if (ActiveLoadPanel <> nil) and ActiveLoadPanel.IsAnimatingShutters then
    Exit;
  if NavigationLocked then
    Exit;
  if HasPendingScriptRequests then
    Exit;
  if GetInnermostScreenLoop.ParentLoop <> nil then
    Exit;
  if Galaxy.IronWill then
  begin
    ShowMessageBoxGI(Screen, LocalizedColorText('FormGameSet2.IronWillText'), mbgCancel or mbgUnused04);
    FullFrameRedrawRequested := True;
    Exit;
  end;
  if Galaxy.SpecialSimulationMode <> 0 then
    Exit;
  Screen.SetCursorActive(False);
  Screen.Present;
  CaptureSavePreview;
  Galaxy.CheckIntegrityChecksum(132);
  CaptureGalaxyPreview(Screen);
  Screen.SetCursorActive(False);
  SaveManagerReturnScreenId := FormToId(Screen);
  SaveGameToFile(SaveManagerScreen.GetQuickSavePath(1), 'QuickSave');
  Galaxy.PrimeIntegrityChecksum(133);
  Screen.SetCursorActive(True);
end;

procedure TfPanelMain.QuickLoad(SlotIndex: Integer);
var
  Text: WideString;
begin
  if (ActiveLoadPanel <> nil) and ActiveLoadPanel.IsAnimatingShutters then
    Exit;
  if NavigationLocked then
    Exit;
  if HasPendingScriptRequests then
    Exit;
  if GetInnermostScreenLoop.ParentLoop <> nil then
    Exit;
  Screen.SetCursorActive(False);
  if SaveManagerScreen.QuickSaveExists(SlotIndex) then
  begin
    if (QuickSaveExtraSlots > 0) or (SlotIndex > 1) then
      Text :=
          ReplaceColoredToken(
              LookupLocalizedTextByKey('FormSaveManager.QueryQuickN'),
              '<Num>',
              WideString(IntToStr(SlotIndex)),
              TextHighlightColorTag
          )
    else
      Text := LookupLocalizedTextByKey('FormSaveManager.QueryQuick');
    if ShowMessageBoxGI(Screen, Text, mbgOK or mbgCancel or mbgQuestion) = mbgResultOK then
    begin
      PendingLoadFileName := AnsiString(SaveManagerScreen.GetQuickSavePath(SlotIndex));
      RequestedScreenId := screenGameLoad;
      Screen.RequestClose(1);
      Exit;
    end;
  end
  else if QuickSaveExtraSlots + 1 >= SlotIndex then
  begin
    if QuickSaveExtraSlots > 0 then
      Text :=
          ReplaceColoredToken(
              LookupLocalizedTextByKey('FormSaveManager.QuickNotExistN'),
              '<Num>',
              WideString(IntToStr(SlotIndex)),
              TextHighlightColorTag
          )
    else
      Text := LookupLocalizedTextByKey('FormSaveManager.QuickNotExist');
    ShowMessageBoxGI(Screen, Text, mbgOK or mbgUnused04);
    FullFrameRedrawRequested := True;
  end;
  Screen.SetCursorActive(True);
  Screen.Present;
end;

procedure TfPanelMain.RefreshStatusTimer(Timer: PCallbackTimerGI; UserData: PtrInt);
begin
  RefreshEndTurnButton;
end;

procedure TfPanelMain.PulseUnreadMessages(Timer: PCallbackTimerGI; UserData: PtrInt);
var
  Control: TObjectGI;
  Finished: Boolean;
  MessageEntry: TMessagePlayer;
  Alpha: Byte;
begin
  PersistentPlayerMessageLock.Enter;
  try
    Inc(MessagePulseStep);
    Finished := True;
    if MessagePanel.Active = True then
    begin
      MessagePulseStep := MessagePulseStep mod 32;
      if MessagePulseStep < 16 then
        Alpha := 255 - MessagePulseStep * 8
      else
        Alpha := 127 + (MessagePulseStep - 16) * 8;
      Control := MessagePanel.FirstChild;
      while Control <> nil do
      begin
        MessageEntry := TMessagePlayer(Control.UserValue);
        if IsPersistentPlayerMessageQueued(MessageEntry, True) and (MessageEntry.Button = Control) then
        begin
          if Control is TGraphButtonGI then
          begin
            if (MessageEntry.Kind in [pmGalaxyNews, pmTip]) and not MessageEntry.WasRead then
            begin
              with Control as TGraphButtonGI do
              begin
                LoadGiByPathIntoGraphBuf(
                    'Bm.MsgPlayer.' + GiResourceSuffix + MessageEntry.GetNormalImageName,
                    ImageNormal.GraphBufControl.GraphBuf
                );
                ImageNormal.GraphBufControl.GraphBuf.ScaleAlpha(
                    Classes.Rect(0, 0, ImageNormal.GraphBufControl.GraphBuf.Width, ImageNormal.GraphBufControl.GraphBuf.Height),
                    Alpha
                );
                Finished := False;
                Invalidate;
              end;
            end
            else if ((Control as TGraphButtonGI).ImageNormal <> nil)
                and ((Control as TGraphButtonGI).ImageNormal.GraphBufControl <> nil) then
            begin
              (Control as TGraphButtonGI).ImageNormal.SetImagePath('GI,Bm.MsgPlayer.' + GiResourceSuffix + MessageEntry.GetNormalImageName);
              (Control as TGraphButtonGI).Invalidate;
            end;
          end;
        end;
        Control := Control.NextSibling;
      end;
    end;
    if Finished and (MessagePulseTimer <> nil) then
    begin
      Screen.CancelCallbackTimer(MessagePulseTimer);
      MessagePulseTimer := nil;
    end;
  finally
    PersistentPlayerMessageLock.Leave;
  end;
end;

procedure TfPanelMain.RefreshEndTurnButton;
var
  Button: TGraphButtonGI;
begin
  Button := EndTurnButton;
  if IsTurnCalculationRunningUI then
    Button.SetDisabled(True)
  else
    Button.SetDisabled(False);
  RefreshMoneyAndCargo;
end;

procedure TfPanelMain.DisableNavigationButtons;
var
  Control: TObjectGI;
begin
  (Screen.GetByName('PM_Ship') as TGraphButtonGI).SetDisabled(True);
  (Screen.GetByName('PM_Gal') as TGraphButtonGI).SetDisabled(True);
  (Screen.GetByName('PM_Quest') as TGraphButtonGI).SetDisabled(True);
  EndTurnButton.SetActive(False);
  Control := Screen.GetByName('PM_Break');
  Control.HelpCallback := ShowControlHelp;
  Control.SetActive(True);
  MenuButton.SetDisabled(True);
end;

procedure TfPanelMain.EnableNavigationButtons;
var
  Control: TObjectGI;
begin
  (Screen.GetByName('PM_Ship') as TGraphButtonGI).SetDisabled(False);
  (Screen.GetByName('PM_Gal') as TGraphButtonGI).SetDisabled(False);
  (Screen.GetByName('PM_Quest') as TGraphButtonGI).SetDisabled(False);
  EndTurnButton.SetActive(True);
  Control := Screen.GetByName('PM_Break');
  Control.HelpCallback := nil;
  Control.SetActive(False);
  MenuButton.SetDisabled(False);
  PostMouseMoveMessage;
end;

procedure TfPanelMain.RebuildMessageButtons(SkipLock: Boolean);
var
  Panel: TPanelGI;
  MessageEntry: TMessagePlayer;
  Button: TGraphButtonGI;
  Child, NextChild: TObjectGI;
  Count, MaxCount, X: Integer;
  PanelScale, ButtonScale, ScaleFactor: Single;
  PanelLeft, PanelRight, PanelBottom: Integer;
  ScreenPosition: TPoint;
  UseRightAnchor: Boolean;
begin
  ClearMessageButtons;
  Panel := nil;
  ScaleFactor := EnsureRange(HudBarScalePercent, MinHudBarScalePercent, MaxHudBarScalePercent) / 100.0;
  if not SkipLock then
    PersistentPlayerMessageLock.Enter;
  try
    Screen.GetByName('PM_Help').SetActive(False);
    if FirstPersistentPlayerMessage = nil then
      Exit;
    DisplayedShipId := 0;
    DisplayedPlanetId := 0;
    Panel := Screen.GetByName('PM_PanelMsg') as TPanelGI;
    Panel.SetActive(True);
    Screen.GetByName('PM_WinMsg').SetActive(False);
    MessageEntry := LastPersistentPlayerMessage;
    Count := 0;
    MaxCount := (Panel.ClientSize.X - 44) div Max(1, Round(22 * ScaleFactor));
    while (MessageEntry <> nil) and (Count < MaxCount) do
    begin
      Inc(Count);
      MessageEntry := MessageEntry.Prev;
    end;
    if MessageEntry = nil then
      MessageEntry := FirstPersistentPlayerMessage;
    X := 0;
    while MessageEntry <> nil do
    begin
      Button := TGraphButtonGI.Create(Panel);
      Button.UserValue := PtrInt(MessageEntry);
      MessageEntry.Button := Button;
      Button.MouseEnterCallback := MessageMouseEnter;
      Button.MouseLeaveCallback := MessageMouseLeave;
      Button.RightButtonDownCallback := MessageRightButtonDown;
      Button.UpCallback := MessageClicked;
      Button.EnterSound := 'Sound.ButtonInfoEnter';
      Button.LeaveSound := 'Sound.ButtonInfoLeave';
      Button.ClickSound := 'Sound.ButtonInfoClick';
      if (MessageEntry.Kind = pmRadio)
          and (GetPlayer <> nil)
          and ((Integer(MessageEntry.Targets[0].ShipId) = GetPlayer.Id)
              or (Integer(MessageEntry.Targets[1].ShipId) = GetPlayer.Id)
              or (Integer(MessageEntry.Targets[2].ShipId) = GetPlayer.Id)) then
        MessageEntry.Kind := pmRadioPlayer;
      if (MessageEntry.Kind in [pmGalaxyNews, pmTip]) and not MessageEntry.WasRead then
      begin
        Button.SetImageNormalPath('GraphBuf');
        Button.ImageNormal.GraphBufControl.SourceHasPerPixelAlpha := True;
        LoadGiByPathIntoGraphBuf(
            'Bm.MsgPlayer.' + GiResourceSuffix + MessageEntry.GetNormalImageName,
            Button.ImageNormal.GraphBufControl.GraphBuf
        );
        Button.ImageNormal.SetSize(Button.ImageNormal.GetContentSize);
        if MessagePulseTimer = nil then
          MessagePulseTimer := Screen.ScheduleCallbackTimer(40, 40, PulseUnreadMessages);
      end
      else
        Button.SetImageNormalPath('GI,Bm.MsgPlayer.' + GiResourceSuffix + MessageEntry.GetNormalImageName);
      Button.SetImageNormalActivePath('GI,Bm.MsgPlayer.' + GiResourceSuffix + MessageEntry.GetActiveImageName);
      Button.SetImageDownPath('GI,Bm.MsgPlayer.' + GiResourceSuffix + MessageEntry.GetPressedImageName);
      Button.HitKind := gbhRect;
      Button.SetSize(Button.GetMaxStateImageSize);
      Button.SetPosition(Classes.Point(X, Panel.ClientSize.Y div 2 - Button.ClientSize.Y div 2));
      X := X + Button.ClientSize.X + 2;
      Button.UpdateStateImagePlacement;
      Button.UpdateStateVisuals;
      MessageEntry := MessageEntry.Next;
    end;
  finally
    if not SkipLock then
      PersistentPlayerMessageLock.Leave;
  end;

  // Scale each dynamic pictogram button as a complete UI subtree. The same
  // effective transform applies to its state images and its rectangular
  // hitbox, unlike SetSize which only changes the button's layout rectangle.
  if (Panel <> nil) and (Panel.FirstChild <> nil) and (ScaleFactor <> 1) then
  begin
    Screen.RootUiObject.UpdateAbsolutePosition;
    PanelScale := Panel.GetDisplayScale;
    ButtonScale := PanelScale * ScaleFactor;
    PanelLeft := Round(Panel.AbsolutePosition.X * PanelScale);
    PanelRight := Round((Panel.AbsolutePosition.X + Panel.ClientSize.X) * PanelScale);
    PanelBottom := Round((Panel.AbsolutePosition.Y + Panel.ClientSize.Y) * PanelScale);
    Child := Panel.FirstChild;
    while Child <> nil do
    begin
      NextChild := Child.NextSibling;
      UseRightAnchor := (Child.LocalPosition.X + Child.ClientSize.X div 2)
          >= (Panel.ClientSize.X div 2);
      if UseRightAnchor then
        ScreenPosition.X := PanelRight - Round((Panel.ClientSize.X - Child.LocalPosition.X) * ButtonScale)
      else
        ScreenPosition.X := PanelLeft + Round(Child.LocalPosition.X * ButtonScale);
      ScreenPosition.Y := PanelBottom - Round((Panel.ClientSize.Y - Child.LocalPosition.Y) * ButtonScale);
      PlaceControlAtScreen(Child, ScreenPosition, ButtonScale);
      Child := NextChild;
    end;
    Screen.RootUiObject.UpdateAbsolutePosition;
    Screen.RootUiObject.UpdateSubtreeHitBounds;
  end;

  RebuildMessageMirror(SkipLock);
  PlayUnreadMessageSounds;
  SlideMessagesIn;
  PostMouseMove;
end;

procedure TfPanelMain.ClearMessageButtons;
var
  Panel: TPanelGI;
  MessageEntry: TMessagePlayer;
begin
  if MessagePulseTimer <> nil then
  begin
    Screen.CancelCallbackTimer(MessagePulseTimer);
    MessagePulseTimer := nil;
  end;
  Panel := Screen.GetByName('PM_PanelMsg') as TPanelGI;
  Panel.SetActive(False);
  Panel.FreeOwnedChildren;
  ClearMessageMirror;
  Screen.GetByName('PM_WinMsg').SetActive(False);
  MessageEntry := LastPersistentPlayerMessage;
  while MessageEntry <> nil do
  begin
    MessageEntry.Button := nil;
    MessageEntry := MessageEntry.Prev;
  end;
end;

function TfPanelMain.IsMessageMirrorEnabled: Boolean;
var
  I, Count: Integer;
  ModFolder: WideString;
begin
  Result := False;
  // SelectedModInfos is a UI-manager cache and may still reflect the list
  // from before ApplyClick. GR_Main.SelectedMods is reloaded from the
  // persisted CurrentMod setting when the game reloads its mod data.
  if SelectedMods = '' then
    Exit;
  Count := CountDelimitedPartsW(SelectedMods, ',');
  for I := 0 to Count - 1 do
  begin
    ModFolder := TrimWideString(ExtractDelimitedPartW(SelectedMods, I, ','));
    ModFolder := ReplaceAllWideString(ModFolder, '/', '\\');
    if CompareText(ModFolder, 'LargeMessageMirror') = 0 then
    begin
      Result := True;
      Exit;
    end;
  end;
end;

procedure TfPanelMain.EnsureMessageMirrorPanel;
var
  PanelSize: TPoint;
  TextColor, FrameColor, FillColor: Cardinal;
begin
  if MessageMirrorPanel <> nil then
    Exit;
  if (MessagePanel = nil) or not IsMessageMirrorEnabled then
    Exit;

  MessageMirrorPanel := TPanelScrollBarGI.Create(MessagePanel.Parent);
  MessageMirrorPanel.ScrollAxis := psaHorizontal;
  MessageMirrorPanel.ScrollType := pstAll;
  MessageMirrorPanel.SetDragScrollingEnabled(True);

  PanelSize := Classes.Point(MessagePanel.ClientSize.X, 80);
  MessageMirrorPanel.SetSize(PanelSize);
  MessageMirrorPanel.SetPosition(
      Classes.Point(MessagePanel.LocalPosition.X, Max(0, MessagePanelRestTop - PanelSize.Y - 8))
  );

  // TPanelGI has no background of its own. Draw a filled frame behind the icons.
  MessageMirrorFrame := TFrameGI.Create(MessageMirrorPanel);
  MessageMirrorFrame.PositionModeW := False;
  MessageMirrorFrame.HitTestDisabled := True;
  MessageMirrorFrame.MouseBlocking := False;
  // Higher depth is drawn earlier in this UI tree; keep the background
  // behind the labels and icon buttons instead of covering them.
  MessageMirrorFrame.SetDepth(1E30);
  FrameColor := CurrentPixelFormat.PackRgbBytes(110, 145, 178);
  FillColor := CurrentPixelFormat.PackRgbBytes(16, 25, 37);
  MessageMirrorFrame.SetColor(FrameColor);
  MessageMirrorFrame.SetFillColor(FillColor);
  MessageMirrorFrame.SetKind(fkRect);
  MessageMirrorFrame.SetFill(True);
  MessageMirrorFrame.SetPosition(Classes.Point(0, 0));
  MessageMirrorFrame.SetSize(PanelSize);

  TextColor := CurrentPixelFormat.PackRgbBytes(225, 235, 245);
  MessageMirrorTitle := TLabelGI.Create(MessageMirrorPanel);
  MessageMirrorTitle.PositionModeW := False;
  MessageMirrorTitle.SetDepth(100);
  MessageMirrorTitle.SetFontName(NormalFontName);
  MessageMirrorTitle.SetText('Сообщения');
  MessageMirrorTitle.SetTextColor(TextColor);
  MessageMirrorTitle.SetTextAlignX(taxLeft);
  MessageMirrorTitle.SetTextAlignY(tayCenter);

  MessageMirrorScaleDownButton := TGraphButtonGI.Create(MessageMirrorPanel);
  MessageMirrorScaleDownButton.PositionModeW := False;
  MessageMirrorScaleDownButton.SetDepth(200);
  MessageMirrorScaleDownButton.HitKind := gbhRect;
  MessageMirrorScaleDownButton.SetCaption('-');
  MessageMirrorScaleDownButton.SetCaptionFontName(NormalFontName);
  MessageMirrorScaleDownButton.SetCaptionColor(TextColor);
  MessageMirrorScaleDownButton.UpCallback := MessageMirrorScaleDownClicked;

  MessageMirrorScaleLabel := TLabelGI.Create(MessageMirrorPanel);
  MessageMirrorScaleLabel.PositionModeW := False;
  MessageMirrorScaleLabel.SetDepth(200);
  MessageMirrorScaleLabel.SetFontName(NormalFontName);
  MessageMirrorScaleLabel.SetTextColor(TextColor);
  MessageMirrorScaleLabel.SetTextAlignX(taxCenter);
  MessageMirrorScaleLabel.SetTextAlignY(tayCenter);

  MessageMirrorScaleUpButton := TGraphButtonGI.Create(MessageMirrorPanel);
  MessageMirrorScaleUpButton.PositionModeW := False;
  MessageMirrorScaleUpButton.SetDepth(200);
  MessageMirrorScaleUpButton.HitKind := gbhRect;
  MessageMirrorScaleUpButton.SetCaption('+');
  MessageMirrorScaleUpButton.SetCaptionFontName(NormalFontName);
  MessageMirrorScaleUpButton.SetCaptionColor(TextColor);
  MessageMirrorScaleUpButton.UpCallback := MessageMirrorScaleUpClicked;

  MessageMirrorPanel.SetActive(False);
end;

procedure TfPanelMain.ClearMessageMirror;
var
  Child, NextChild: TObjectGI;
begin
  if MessageMirrorPanel = nil then
    Exit;

  if MessageMirrorIconSpacer <> nil then
  begin
    MessageMirrorIconSpacer.Free;
    MessageMirrorIconSpacer := nil;
  end;

  Child := MessageMirrorPanel.FirstChild;
  while Child <> nil do
  begin
    NextChild := Child.NextSibling;
    // Keep the frame, title and scale controls; remove only generated icons.
    if (Child is TGraphButtonGI)
        and (Child <> MessageMirrorScaleDownButton)
        and (Child <> MessageMirrorScaleUpButton) then
      Child.Free;
    Child := NextChild;
  end;
  MessageMirrorPanel.SetScrollOffset(Classes.Point(0, 0));
  MessageMirrorPanel.SetActive(False);
end;

procedure TfPanelMain.FinalizeMessageMirror;
begin
  if MessageMirrorPanel <> nil then
  begin
    MessageMirrorPanel.SetActive(False);
    MessageMirrorPanel.Free;
  end;
  MessageMirrorPanel := nil;
  MessageMirrorFrame := nil;
  MessageMirrorTitle := nil;
  MessageMirrorScaleLabel := nil;
  MessageMirrorScaleDownButton := nil;
  MessageMirrorScaleUpButton := nil;
  MessageMirrorIconSpacer := nil;
end;

procedure TfPanelMain.MessageMirrorScaleDownClicked(Sender: TObjectGI);
begin
  if MessageMirrorScalePercent > 100 then
  begin
    Dec(MessageMirrorScalePercent, 25);
    RebuildMessageMirror(False);
  end;
end;

procedure TfPanelMain.MessageMirrorScaleUpClicked(Sender: TObjectGI);
begin
  if MessageMirrorScalePercent < 250 then
  begin
    Inc(MessageMirrorScalePercent, 25);
    RebuildMessageMirror(False);
  end;
end;

procedure TfPanelMain.UpdateMessageMirrorPosition;
begin
  // Keep the mirror above the original message strip's resting position.
  // The original strip temporarily slides down to make room for HUD help text.
  if MessageMirrorPanel <> nil then
    MessageMirrorPanel.SetPosition(
        Classes.Point(
            MessagePanel.LocalPosition.X
                + (MessagePanel.ClientSize.X - MessageMirrorPanel.ClientSize.X) div 2,
            Max(0, MessagePanelRestTop - MessageMirrorPanel.ClientSize.Y - 8)
        )
    );
end;

procedure TfPanelMain.RebuildMessageMirror(SkipLock: Boolean);
var
  MessageEntry: TMessagePlayer;
  Button: TGraphButtonGI;
  Child: TObjectGI;
  ImageSize, ButtonSize, PanelSize: TPoint;
  NormalPath, ActivePath, DownPath: WideString;
  X, Count, MirrorHeight, MaxIconHeight, Gap, Padding, TitleHeight: Integer;
  ScaleControlSize, ScaleLabelWidth, ControlsWidth, IconTop: Integer;
  ScaleFactor: Single;
  PanelMaxWidth: Integer;

  procedure PrepareScaledState(Image: TImageGI; SourceSize: TPoint; Scale: Single);
  var
    ScaledSize: TPoint;
    SourcePath: WideString;
  begin
    if Image = nil then
      Exit;
    ScaledSize := Classes.Point(
        Max(1, Round(SourceSize.X * Scale)),
        Max(1, Round(SourceSize.Y * Scale))
    );
    SourcePath := Image.GetImagePath;
    // The original controls render GI assets at their native texture size;
    // changing only their bounds does not enlarge the pixels. Decode each
    // state into a GraphBuf and resample it to the requested output size.
    if Pos('GI,', SourcePath) = 1 then
      Delete(SourcePath, 1, 3);
    if SourcePath = '' then
      Exit;
    Image.SetImagePath('GraphBuf');
    Image.DisplayScale := 1;
    Image.SetSize(ScaledSize);
    Image.SetPosition(Classes.Point(0, 0));
    Image.GraphBufControl.LoadScaledGiPath(SourcePath);
  end;

begin
  EnsureMessageMirrorPanel;
  if MessageMirrorPanel = nil then
    Exit;
  ClearMessageMirror;
  if not IsMessageMirrorEnabled then
    Exit;
  if not SkipLock then
    PersistentPlayerMessageLock.Enter;
  try
    ScaleFactor := MessageMirrorScalePercent / 100;
    Padding := Max(6, Round(8 * ScaleFactor));
    TitleHeight := Max(24, Round(20 * ScaleFactor));
    Gap := Max(4, Round(6 * ScaleFactor));
    ScaleControlSize := Max(22, Round(20 * ScaleFactor));
    ScaleLabelWidth := Max(38, Round(40 * ScaleFactor));
    ControlsWidth := ScaleControlSize * 2 + ScaleLabelWidth + Gap * 2;
    X := Padding;
    Count := 0;
    MaxIconHeight := 0;

    MessageMirrorPanel.SetSize(Classes.Point(MessagePanel.ClientSize.X, 80));
    MessageMirrorPanel.SetActive(True);
    MessageEntry := FirstPersistentPlayerMessage;
    while MessageEntry <> nil do
    begin
      Button := TGraphButtonGI.Create(MessageMirrorPanel);
      Button.UserValue := PtrInt(MessageEntry);
      Button.MouseEnterCallback := MessageMouseEnter;
      Button.MouseLeaveCallback := MessageMouseLeave;
      Button.UpCallback := MessageClicked;
      Button.EnterSound := 'Sound.ButtonInfoEnter';
      Button.LeaveSound := 'Sound.ButtonInfoLeave';
      Button.ClickSound := 'Sound.ButtonInfoClick';

      NormalPath := 'GI,Bm.MsgPlayer.' + GiResourceSuffix + MessageEntry.GetNormalImageName;
      ActivePath := 'GI,Bm.MsgPlayer.' + GiResourceSuffix + MessageEntry.GetActiveImageName;
      DownPath := 'GI,Bm.MsgPlayer.' + GiResourceSuffix + MessageEntry.GetPressedImageName;
      Button.SetImageNormalPath(NormalPath);
      Button.SetImageNormalActivePath(ActivePath);
      Button.SetImageDownPath(DownPath);
      Button.HitKind := gbhRect;

      ImageSize := Button.GetMaxStateImageSize;
      if (ImageSize.X <= 0) or (ImageSize.Y <= 0) then
        ImageSize := Classes.Point(22, 22);
      ButtonSize := Classes.Point(
          Max(1, Round(ImageSize.X * ScaleFactor)),
          Max(1, Round(ImageSize.Y * ScaleFactor))
      );

      PrepareScaledState(Button.ImageNormal, ImageSize, ScaleFactor);
      PrepareScaledState(Button.ImageNormalActive, ImageSize, ScaleFactor);
      PrepareScaledState(Button.ImageDown, ImageSize, ScaleFactor);

      Button.SetSize(ButtonSize);
      Button.PositionModeW := True;
      Button.SetPosition(Classes.Point(X, 0));
      Button.UpdateStateImagePlacement;
      Button.UpdateStateVisuals;

      X := X + ButtonSize.X + Gap;
      if ButtonSize.Y > MaxIconHeight then
        MaxIconHeight := ButtonSize.Y;
      Inc(Count);
      MessageEntry := MessageEntry.Next;
    end;

    MirrorHeight := Padding + TitleHeight + MaxIconHeight + Padding;
    if Count = 0 then
      MirrorHeight := Padding + TitleHeight + Padding;
    // Keep the mirror compact. If the icon row is longer than the viewport,
    // the existing horizontal scrollbar provides access to the remaining icons.
    PanelMaxWidth := Max(1, Min(MessagePanel.ClientSize.X,
        Max(220, MessagePanel.ClientSize.X div 2)));
    PanelSize := Classes.Point(
        Min(PanelMaxWidth, Max(220, X + ControlsWidth + Padding)),
        MirrorHeight
    );
    MessageMirrorPanel.SetSize(PanelSize);
    MessageMirrorPanel.SetPosition(
        Classes.Point(
            MessagePanel.LocalPosition.X
                + (MessagePanel.ClientSize.X - PanelSize.X) div 2,
            Max(0, MessagePanelRestTop - MirrorHeight - 8)
        )
    );

    MessageMirrorFrame.SetPosition(Classes.Point(0, 0));
    MessageMirrorFrame.SetSize(PanelSize);

    MessageMirrorTitle.SetPosition(Classes.Point(Padding, 0));
    MessageMirrorTitle.SetSize(
        Classes.Point(Max(1, PanelSize.X - ControlsWidth - Padding * 2), TitleHeight)
    );

    MessageMirrorScaleDownButton.SetSize(Classes.Point(ScaleControlSize, TitleHeight));
    MessageMirrorScaleDownButton.SetPosition(Classes.Point(PanelSize.X - ControlsWidth, 0));
    MessageMirrorScaleLabel.SetText(IntToWideString(MessageMirrorScalePercent) + '%');
    MessageMirrorScaleLabel.SetPosition(
        Classes.Point(PanelSize.X - ControlsWidth + ScaleControlSize + Gap, 0)
    );
    MessageMirrorScaleLabel.SetSize(Classes.Point(ScaleLabelWidth, TitleHeight));
    MessageMirrorScaleUpButton.SetSize(Classes.Point(ScaleControlSize, TitleHeight));
    MessageMirrorScaleUpButton.SetPosition(Classes.Point(PanelSize.X - ScaleControlSize, 0));

    IconTop := TitleHeight + Padding div 2;
    Child := MessageMirrorPanel.FirstChild;
    while Child <> nil do
    begin
      if (Child is TGraphButtonGI)
          and (Child <> MessageMirrorScaleDownButton)
          and (Child <> MessageMirrorScaleUpButton) then
        Child.SetPosition(
            Classes.Point(
                Child.LocalPosition.X,
                IconTop + (MaxIconHeight - Child.ClientSize.Y) div 2
            )
        );
      Child := Child.NextSibling;
    end;

    // Keep fixed scale controls clear of the final icon at the end of a swipe.
    MessageMirrorIconSpacer := TObjectGI.Create(MessageMirrorPanel);
    MessageMirrorIconSpacer.PositionModeW := True;
    MessageMirrorIconSpacer.HitTestDisabled := True;
    MessageMirrorIconSpacer.MouseBlocking := False;
    MessageMirrorIconSpacer.SetPosition(Classes.Point(X, 0));
    MessageMirrorIconSpacer.SetSize(Classes.Point(ControlsWidth + Padding, 1));

    MessageMirrorPanel.UpdateScrollRanges;
    MessageMirrorPanel.SetScrollOffset(Classes.Point(0, 0));
    MessageMirrorPanel.SetActive(Count > 0);

    LogGameMessage(
        gllInfo,
        'ui',
        'LargeMessageMirror: icons=' + IntToWideString(Count)
            + ', scale=' + IntToWideString(MessageMirrorScalePercent) + '%'
    );
  finally
    if not SkipLock then
      PersistentPlayerMessageLock.Leave;
  end;
end;

function TfPanelMain.RemoveDismissibleMessages(Key: WideString): Boolean;
begin
  Result := False;
  if RemovePlayerMessagesExceptKinds(Key, [pmQuestActive, pmStorage], False) then
  begin
    RebuildMessageButtons(False);
    SoundManager.PlaySound('Sound.DelMsg');
    Result := True;
  end;
end;

procedure TfPanelMain.MessageMouseEnter(Sender: TObjectGI);
var
  MessageEntry: TMessagePlayer;
  Panel: TPanelGI;
  Window: TWindowGI;
  LabelControl: TLabelGI;
begin
  PersistentPlayerMessageLock.Enter;
  try
    MessageEntry := TMessagePlayer(Sender.UserValue);
    if not IsPersistentPlayerMessageQueued(MessageEntry, True) then
      Exit;
    Panel := Screen.GetByName('PM_PanelMsg') as TPanelGI;
    Window := Screen.GetByName('PM_WinMsg') as TWindowGI;
    LabelControl := Screen.GetByName('PM_LabelMsg') as TLabelGI;
    LabelControl.SetTextAlignY(tayAuto);
    LabelControl.SetText(MessageEntry.Text);
    LabelControl.SetTextAlignY(tayCenterEx);
    Window.SetSize(
        Classes.Point(
            LabelControl.ClientSize.X + Window.WorkSubRect.Left + Window.WorkSubRect.Right,
            LabelControl.ClientSize.Y + Window.WorkSubRect.Top + Window.WorkSubRect.Bottom
        )
    );
    Window.UpdateAutoGeometry;
    Window.SetPosition(Classes.Point(Window.LocalPosition.X, Panel.LocalPosition.Y - Window.ClientSize.Y - 5 - 5));
    Window.SetActive(True);
    LabelControl.SetSize(
        Classes.Point(
            Window.ClientSize.X - Window.WorkSubRect.Left - Window.WorkSubRect.Right,
            Window.ClientSize.Y - Window.WorkSubRect.Top - Window.WorkSubRect.Bottom
        )
    );
    if not MessageEntry.WasRead then
    begin
      MessageEntry.WasRead := True;
      if MessageEntry.Kind = pmTip then
        MessageEntry.Turn := Galaxy.CurrentTurn;
    end;
    LabelControl.SetPosition(Window.WorkSubRect.TopLeft);
    Window.SetPosition(
        Classes.Point(Sender.HitTestBounds.Left + Sender.ClientSize.X div 2, Sender.HitTestBounds.Top - Window.ClientSize.Y - 5)
    );
  finally
    PersistentPlayerMessageLock.Leave;
  end;
end;

procedure TfPanelMain.MessageMouseLeave(Sender: TObjectGI);
begin
  Screen.GetByName('PM_WinMsg').SetActive(False);
end;

procedure TfPanelMain.DeleteMessage(Sender: TObjectGI; KeyState: Cardinal; Point: TPoint; SkipLock: Boolean);
var
  MessageEntry: TMessagePlayer;
  Control: TObjectGI;
  Animation: TgaiGI;
begin
  if not SkipLock then
    PersistentPlayerMessageLock.Enter;
  try
    MessageEntry := TMessagePlayer(Sender.UserValue);
    if not IsPersistentPlayerMessageQueued(MessageEntry, True) then
      Exit;
    if MessageEntry.Kind in [pmQuestActive, pmStorage] then
      Exit;
    Control := MessagePanel.FirstChild;
    while Control <> nil do
    begin
      if (Control is TgaiGI) and Control.Active then
        Break;
      Control := Control.NextSibling;
    end;
    if Control <> nil then
    begin
      if AuxiliaryItems.IndexOf(MessageEntry) < 0 then
        AuxiliaryItems.Add(MessageEntry);
    end
    else
    begin
      Screen.GetByName('PM_WinMsg').SetActive(False);
      SoundManager.PlaySound('Sound.DelMsg');
      Sender.SetActive(False);
      Animation := TgaiGI.Create(MessagePanel);
      Animation.SetImagePath('Bm.PanelMain2.MsgDel');
      Animation.SequenceIndex := 0;
      Animation.UpdateAutoGeometry;
      Animation.SetSize(Animation.GetContentSize);
      Animation.SetOrigin(HalfPoint(Animation.ClientSize));
      Animation.SetPosition(AddPoints(Sender.LocalPosition, HalfPoint(Sender.ClientSize)));
      Animation.RestartPlayback;
      Animation.FrameAdvancedCallback := AdvanceMessageDeletion;
      Animation.CycleCompleteCallback := FinishMessageDeletion;
      Animation.UserValue := PtrInt(MessageEntry);
      Animation.UserIndex := PtrInt(Sender);
      Control := MessagePanel.FirstChild;
      while Control <> nil do
      begin
        Control.UserState := Control.LocalPosition.X;
        Control := Control.NextSibling;
      end;
    end;
  finally
    if not SkipLock then
      PersistentPlayerMessageLock.Leave;
  end;
end;

procedure TfPanelMain.MessageRightButtonDown(Sender: TObjectGI; KeyState: Cardinal; Point: TPoint);
begin
  DeleteMessage(Sender, KeyState, Point, False);
  BreakUiMessage;
end;

procedure TfPanelMain.AdvanceMessageDeletion(Sender: TObjectGI);
var
  Progress: Double;
  Control, DeletedButton: TObjectGI;
begin
  DeletedButton := TObjectGI(Sender.UserIndex);
  Progress := (Sender as TgaiGI).SequenceFrame / (Sender as TgaiGI).SequenceFrameCount;
  Control := MessagePanel.FirstChild;
  while Control <> nil do
  begin
    if Control is TGraphButtonGI then
      Control.SetPosition(Classes.Point(Control.UserState, Control.LocalPosition.Y));
    Control := Control.NextSibling;
  end;
  if (Screen.GetByName('PM_PanelMsg').ClientSize.X - 22) div 22 < CountPersistentPlayerMessages then
  begin
    Control := DeletedButton.PrevSibling;
    while Control <> nil do
    begin
      if Control is TGraphButtonGI then
        Control.SetPosition(
            Classes.Point(Control.LocalPosition.X + Round((DeletedButton.ClientSize.X + 2) * Progress), Control.LocalPosition.Y)
        );
      Control := Control.PrevSibling;
    end;
  end
  else
  begin
    Control := DeletedButton.NextSibling;
    while Control <> nil do
    begin
      if Control is TGraphButtonGI then
        Control.SetPosition(
            Classes.Point(Control.LocalPosition.X - Round((DeletedButton.ClientSize.X + 2) * Progress), Control.LocalPosition.Y)
        );
      Control := Control.NextSibling;
    end;
  end;
  PostMouseMove;
end;

procedure TfPanelMain.FinishMessageDeletion(Sender: TObjectGI);
var
  MessageEntry: TMessagePlayer;
  Control: TObjectGI;
begin
  PersistentPlayerMessageLock.Enter;
  try
    if not IsPersistentPlayerMessageQueued(TMessagePlayer(Sender.UserValue), True) then
      Exit;
    RemovePersistentPlayerMessage(TMessagePlayer(Sender.UserValue), True);
    // Native retains this cast even though the with-scope uses the outer Sender.
    with Sender as TgaiGI do
      Sender.Free;
    RebuildMessageButtons(True);
    if AuxiliaryItems.Count > 0 then
    begin
      MessageEntry := AuxiliaryItems[0];
      Control := MessagePanel.FirstChild;
      while Control <> nil do
      begin
        if TMessagePlayer(Control.UserValue) = MessageEntry then
          Break;
        Control := Control.NextSibling;
      end;
      if Control <> nil then
      begin
        AuxiliaryItems.Delete(0);
        try
          DeleteMessage(Control, 0, Classes.Point(0, 0), True);
        except
        end;
        Exit;
      end;
    end;
  finally
    PersistentPlayerMessageLock.Leave;
  end;
end;

procedure TfPanelMain.SlideMessagesIn;
begin
  MessageSlideDirection := -1;
  if MessageSlideTimer <> nil then
  begin
    Screen.CancelCallbackTimer(MessageSlideTimer);
    MessageSlideTimer := nil;
  end;
  if MessagePanel.LocalPosition.Y > MessagePanelRestTop then
    MessageSlideTimer := Screen.ScheduleCallbackTimer(10, 10, AdvanceMessageSlide);
end;

procedure TfPanelMain.SlideMessagesOut;
begin
  MessageSlideDirection := 1;
  if MessageSlideTimer <> nil then
  begin
    Screen.CancelCallbackTimer(MessageSlideTimer);
    MessageSlideTimer := nil;
  end;
  if MessagePanel.LocalPosition.Y < MessagePanelHiddenTop then
    MessageSlideTimer := Screen.ScheduleCallbackTimer(10, 10, AdvanceMessageSlide);
end;

procedure TfPanelMain.AdvanceMessageSlide(Timer: PCallbackTimerGI; UserData: PtrInt);
begin
  if MessageSlideDirection < 0 then
  begin
    if MessagePanel.LocalPosition.Y <= MessagePanelRestTop then
    begin
      if MessageSlideTimer <> nil then
      begin
        Screen.CancelCallbackTimer(MessageSlideTimer);
        MessageSlideTimer := nil;
      end;
    end
    else
      MessagePanel.SetPosition(Classes.Point(MessagePanel.LocalPosition.X, MessagePanel.LocalPosition.Y + MessageSlideDirection));
  end
  else
  begin
    if MessagePanel.LocalPosition.Y >= MessagePanelHiddenTop then
    begin
      if MessageSlideTimer <> nil then
      begin
        Screen.CancelCallbackTimer(MessageSlideTimer);
        MessageSlideTimer := nil;
      end;
    end
    else
      MessagePanel.SetPosition(Classes.Point(MessagePanel.LocalPosition.X, MessagePanel.LocalPosition.Y + MessageSlideDirection));
  end;
  UpdateMessageMirrorPosition;
end;

procedure TfPanelMain.MessageClicked(Sender: TObjectGI);
var
  MessageEntry: TMessagePlayer;
  Ship: TShip;
  Planet: TPlanet;
  ShipId, PlanetId: Cardinal;
  Attempts: Integer;
  FilmObject: TEFilmObj;
begin
  if (CurrentScreenId <> screenStarMap) or ((StarMapScreen.Mode <> smmOrders) and (StarMapScreen.Mode <> smmTurnFilm)) then
    Exit;
  PersistentPlayerMessageLock.Enter;
  try
    MessageEntry := TMessagePlayer(Sender.UserValue);
    if not IsPersistentPlayerMessageQueued(MessageEntry, True) then
      Exit;
    Attempts := 0;
    while Attempts < 3 do
    begin
      ShipId := 0;
      PlanetId := 0;
      if (DisplayedShipId = 0) and (DisplayedPlanetId = 0) then
      begin
        ShipId := MessageEntry.Targets[0].ShipId;
        if ShipId < 1 then
          PlanetId := MessageEntry.Targets[0].PlanetId;
        if (ShipId < 1) and (PlanetId < 1) then
          Exit;
      end
      else
      begin
        if MessageEntry.Targets[0].ShipId = DisplayedShipId then
          ShipId := MessageEntry.Targets[1].ShipId
        else if MessageEntry.Targets[1].ShipId = DisplayedShipId then
          ShipId := MessageEntry.Targets[2].ShipId
        else if MessageEntry.Targets[2].ShipId = DisplayedShipId then
          ShipId := MessageEntry.Targets[0].ShipId;
        if MessageEntry.Targets[0].PlanetId = DisplayedPlanetId then
          PlanetId := MessageEntry.Targets[1].PlanetId
        else if MessageEntry.Targets[1].PlanetId = DisplayedPlanetId then
          PlanetId := MessageEntry.Targets[2].PlanetId
        else if MessageEntry.Targets[2].PlanetId = DisplayedPlanetId then
          PlanetId := MessageEntry.Targets[0].PlanetId;
        if (ShipId < 1) and (PlanetId < 1) then
        begin
          ShipId := MessageEntry.Targets[0].ShipId;
          if ShipId < 1 then
            PlanetId := MessageEntry.Targets[0].PlanetId;
        end;
        if (ShipId < 1) and (PlanetId < 1) then
          Exit;
      end;
      DisplayedShipId := ShipId;
      DisplayedPlanetId := PlanetId;
      if DisplayedShipId <> 0 then
      begin
        if StarMapScreen.Mode = smmOrders then
        begin
          Ship := Galaxy.IdToShip(DisplayedShipId, False) as TShip;
          if (Ship <> nil) and Ship.InNormalSpace and (Ship.CurrentStar = GetPlayer.CurrentStar) then
          begin
            StarMapScreen.SetMapCenterManually(TruncatePointF(Ship.Position));
            StarMapScreen.AddMapAnimation(Ship.Position, 'Bm.SI.' + GiResourceSuffix + 'Ring', 0);
            StarMapScreen.AddMapAnimation(Ship.Position, 'Bm.SI.' + GiResourceSuffix + 'Ring', 200);
            StarMapScreen.AddMapAnimation(Ship.Position, 'Bm.SI.' + GiResourceSuffix + 'Ring', 400);
            Break;
          end;
        end
        else
        begin
          FilmObject := SecondaryFilm.FindObjectById('Ship2', DisplayedShipId);
          if (FilmObject <> nil) and (FilmObject.SceneObject <> nil) then
          begin
            StarMapScreen.SetMapCenterManually(TruncatePointF(FilmObject.SceneObject.Position));
            Break;
          end;
        end;
      end
      else if DisplayedPlanetId <> 0 then
      begin
        if StarMapScreen.Mode = smmOrders then
        begin
          Planet := Galaxy.IdToPlanet(DisplayedPlanetId, False) as TPlanet;
          if (Planet <> nil) and (Planet.CurrentStar = GetPlayer.CurrentStar) then
          begin
            StarMapScreen.SetMapCenterManually(TruncatePointF(Planet.GetPosition));
            StarMapScreen.AddMapAnimation(Planet.GetPosition, 'Bm.SI.' + GiResourceSuffix + 'Ring', 0);
            StarMapScreen.AddMapAnimation(Planet.GetPosition, 'Bm.SI.' + GiResourceSuffix + 'Ring', 200);
            StarMapScreen.AddMapAnimation(Planet.GetPosition, 'Bm.SI.' + GiResourceSuffix + 'Ring', 400);
            Break;
          end;
        end
        else
        begin
          FilmObject := SecondaryFilm.FindObjectById('Planet', DisplayedPlanetId);
          if (FilmObject <> nil) and (FilmObject.SceneObject <> nil) then
          begin
            StarMapScreen.SetMapCenterManually(TruncatePointF(FilmObject.SceneObject.Position));
            Break;
          end;
        end;
      end;
      Inc(Attempts);
    end;
  finally
    PersistentPlayerMessageLock.Leave;
  end;
end;

procedure TfPanelMain.PlayUnreadMessageSounds;
var
  MessageEntry: TMessagePlayer;
  PlayedNew, PlayedLiberation, PlayedQuestOk, PlayedQuestCancel: Boolean;
begin
  PlayedNew := False;
  PlayedLiberation := False;
  PlayedQuestOk := False;
  PlayedQuestCancel := False;
  PersistentPlayerMessageLock.Enter;
  try
    MessageEntry := FirstPersistentPlayerMessage;
    while MessageEntry <> nil do
    begin
      if not MessageEntry.NotificationSoundPlayed then
        if MessageEntry.Kind in [pmGalaxyNews..pmTip, pmShipNegative] then
          if not PlayedQuestOk and (MessageEntry.Kind = pmQuestSucceeded) then
          begin
            PlayedQuestOk := True;
            SoundManager.PlaySound('Sound.QuestOk');
          end
          else if not PlayedQuestCancel and (MessageEntry.Kind = pmQuestCancelled) then
          begin
            PlayedQuestCancel := True;
            SoundManager.PlaySound('Sound.QuestCancel');
          end
          else if not PlayedNew and (MessageEntry.NotificationSoundKind = 0) then
          begin
            PlayedNew := True;
            SoundManager.PlaySound('Sound.NewMsg');
          end
          else if not PlayedLiberation and (MessageEntry.NotificationSoundKind = 1) then
          begin
            PlayedLiberation := True;
            SoundManager.PlaySound('Sound.LiberationSystem');
          end;
      MessageEntry := MessageEntry.Next;
    end;
    MessageEntry := FirstPersistentPlayerMessage;
    while MessageEntry <> nil do
    begin
      MessageEntry.NotificationSoundPlayed := True;
      MessageEntry := MessageEntry.Next;
    end;
  finally
    PersistentPlayerMessageLock.Leave;
  end;
end;

procedure TfPanelMain.FlashMoneyWarning;
begin
  if MoneyWarningTimer <> nil then
  begin
    Screen.CancelCallbackTimer(MoneyWarningTimer);
    MoneyWarningTimer := nil;
  end;
  MoneyWarningTimer := Screen.ScheduleCallbackTimer(100, 100, AdvanceMoneyWarning);
  MoneyWarningActive := True;
  MoneyWarningTicks := 6;
  RefreshMoneyAndCargo;
end;

procedure TfPanelMain.AdvanceMoneyWarning(Timer: PCallbackTimerGI; UserData: PtrInt);
begin
  Dec(MoneyWarningTicks);
  if MoneyWarningTicks <= 0 then
  begin
    if MoneyWarningTimer <> nil then
    begin
      Screen.CancelCallbackTimer(MoneyWarningTimer);
      MoneyWarningTimer := nil;
    end;
    MoneyWarningActive := False;
  end;
  RefreshMoneyAndCargo;
end;

procedure TfPanelMain.FlashCargoWarning;
begin
  if CargoWarningTimer <> nil then
  begin
    Screen.CancelCallbackTimer(CargoWarningTimer);
    CargoWarningTimer := nil;
  end;
  CargoWarningTimer := Screen.ScheduleCallbackTimer(100, 100, AdvanceCargoWarning);
  CargoWarningActive := True;
  CargoWarningTicks := 6;
  RefreshMoneyAndCargo;
end;

procedure TfPanelMain.AdvanceCargoWarning(Timer: PCallbackTimerGI; UserData: PtrInt);
begin
  Dec(CargoWarningTicks);
  if CargoWarningTicks <= 0 then
  begin
    if CargoWarningTimer <> nil then
    begin
      Screen.CancelCallbackTimer(CargoWarningTimer);
      CargoWarningTimer := nil;
    end;
    CargoWarningActive := False;
  end;
  RefreshMoneyAndCargo;
end;

procedure TfPanelMain.ShowControlHelp(Sender: TObjectGI; Visible: Boolean);
var
  LabelControl: TLabelGI;
begin
  LabelControl := HelpLabel;
  if (Sender = nil) or (Sender.HelpText = '') then
    Visible := False;
  if Visible then
    SlideMessagesOut
  else
    SlideMessagesIn;
  LabelControl.SetActive(Visible);
  if Sender = nil then
    LabelControl.SetText('')
  else
    LabelControl.SetText(Sender.HelpText);
end;

procedure TfPanelMain.ShowHelpText(Text: WideString; Visible: Boolean);
var
  LabelControl: TLabelGI;
begin
  LabelControl := HelpLabel;
  if Visible then
    SlideMessagesOut
  else
    SlideMessagesIn;
  LabelControl.SetActive(Visible);
  LabelControl.SetText(Text);
end;

procedure TfPanelMain.ProcessKeyDown(Key: Cardinal);
begin
  if IsVirtualKeyDown(VK_CONTROL) or IsVirtualKeyDown(VK_SHIFT) or IsVirtualKeyDown(VK_MENU) then
    Exit;
  if (ActiveLoadPanel <> nil) and ActiveLoadPanel.IsAnimatingShutters then
    Exit;
  if NavigationLocked then
    Exit;
  if HasPendingScriptRequests then
    Exit;
  if IsTurnCalculationRunningUI then
    Exit;
  if Key = VK_F2 then
  begin
    if Galaxy.IronWill then
      ShowMessageBoxGI(Screen, LocalizedColorText('FormGameSet2.IronWillText'), mbgCancel or mbgUnused04)
    else if Galaxy.SpecialSimulationMode = 0 then
    begin
      CaptureSavePreview;
      Galaxy.CheckIntegrityChecksum(100);
      CaptureGalaxyPreview(Screen);
      Galaxy.PrimeIntegrityChecksum(101);
      SaveManagerReturnScreenId := FormToId(Screen);
      SaveManagerMode := smmSave;
      RequestedScreenId := screenSaveManager;
      Screen.RequestClose(1);
    end;
  end
  else if Key = VK_F3 then
  begin
    SaveManagerReturnScreenId := FormToId(Screen);
    SaveManagerMode := smmLoad;
    RequestedScreenId := screenSaveManager;
    Screen.RequestClose(1);
  end
  else if Key = VK_SPACE then
    EndTurnClicked(nil)
  else if Key = Ord('M') then
    GalaxyClicked(nil)
  else if Key = Ord('S') then
    ShipClicked(nil)
  else if Key = Ord('R') then
    QuestClicked(nil)
  else if Key = VK_F1 then
    JournalClicked(nil)
  else if Key = VK_ESCAPE then
    MenuClicked(nil)
  else if Key = VK_F5 then
    QuickSave
  else if Key = VK_F6 then
    QuickLoad(3)
  else if Key = VK_F7 then
    QuickLoad(2)
  else if Key = VK_F8 then
    QuickLoad(1)
  else if Key = VK_F11 then
    if not RemoveDismissibleMessages('GOODS') then
      RemoveDismissibleMessages('');
end;

procedure TfPanelMain.PostMouseMove;
var
  Point: TPoint;
begin
  GetGameMouse(Point);

  PostGameMessage(WM_MOUSEMOVE, 0, SmallInt(Point.X) or (SmallInt(Point.Y) shl 16));
end;

constructor TMessageLoopGIWithMainPanel.Create;
begin
  inherited Create;
  MainPanel := TfPanelMain.Create;
end;

destructor TMessageLoopGIWithMainPanel.Destroy;
begin
  if MainPanel <> nil then
  begin
    // The mirror is attached to the global UI tree, not owned by MainPanel.
    // Destroy it while its callback target is still alive.
    MainPanel.FinalizeMessageMirror;
    MainPanel.Free;
    MainPanel := nil;
  end;
  inherited Destroy;
end;

end.
