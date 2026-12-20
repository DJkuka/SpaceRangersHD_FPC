unit GI_PanelExpand;

{$I GameOptions.inc}

interface

uses
  Classes,
  GI_Image,
  GI_MessageLoop,
  Types;

procedure ExpandPanelBackground(
    Panel: TObjectGI;
    Background: TImageGI;
    HorizontalPercent: Integer;
    VerticalPercent: Integer
);

implementation

procedure ExpandPanelBackground(
    Panel: TObjectGI;
    Background: TImageGI;
    HorizontalPercent: Integer;
    VerticalPercent: Integer
);
var
  PanelPosition, PanelSize, BackgroundPosition, BackgroundSize: TPoint;
  PaddingX, PaddingY: Integer;
  BackgroundIsChild: Boolean;
  Child, NextChild: TObjectGI;
begin
  if (Panel = nil) or (Background = nil) or (Panel.Parent = nil) then
    Exit;
  BackgroundIsChild := Background.Parent = Panel;
  // The background can either be a child of its panel or a sibling in the
  // same parent container. In both cases its frame is enlarged independently
  // from the controls that sit on top of it.
  if not BackgroundIsChild and (Background.Parent <> Panel.Parent) then
    Exit;
  if (HorizontalPercent <= 0) and (VerticalPercent <= 0) then
    Exit;

  PanelPosition := Panel.LocalPosition;
  PanelSize := Panel.ClientSize;
  BackgroundPosition := Background.LocalPosition;
  BackgroundSize := Background.ClientSize;

  // For right-side panels, the added width is placed on the left, toward the
  // center of the 2000x1200 viewport. The bottom edge remains fixed.
  PaddingX := Round(PanelSize.X * HorizontalPercent / 100.0);
  PaddingY := Round(PanelSize.Y * VerticalPercent / 100.0);
  if PaddingX < 0 then
    PaddingX := 0;
  if PaddingY < 0 then
    PaddingY := 0;
  if (PaddingX = 0) and (PaddingY = 0) then
    Exit;

  Panel.SetPosition(Classes.Point(PanelPosition.X - PaddingX, PanelPosition.Y - PaddingY));
  Panel.SetSize(Classes.Point(PanelSize.X + PaddingX, PanelSize.Y + PaddingY));

  // Counter-shift every foreground child. The buttons, labels, status values,
  // and their hit areas therefore remain at their original screen positions.
  Child := Panel.FirstChild;
  while Child <> nil do
  begin
    NextChild := Child.NextSibling;
    if Child <> Background then
      Child.SetPosition(
          Classes.Point(Child.LocalPosition.X + PaddingX, Child.LocalPosition.Y + PaddingY)
      );
    Child := NextChild;
  end;

  if BackgroundIsChild then
    Background.SetPosition(BackgroundPosition)
  else
    Background.SetPosition(
        Classes.Point(BackgroundPosition.X - PaddingX, BackgroundPosition.Y - PaddingY)
    );
  Background.SetSize(
      Classes.Point(BackgroundSize.X + PaddingX, BackgroundSize.Y + PaddingY)
  );

  Panel.Parent.UpdateAbsolutePosition;
  Panel.Parent.UpdateSubtreeHitBounds;
  Panel.Parent.Invalidate;
end;

end.
