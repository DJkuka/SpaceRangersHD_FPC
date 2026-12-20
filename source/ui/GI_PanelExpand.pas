unit GI_PanelExpand;

{$I GameOptions.inc}

interface

uses
  GI_Image,
  GI_Main,
  Types;

procedure ExpandPanelBackground(
    Panel: TObjectGI;
    Background: TImageGI;
    HorizontalPercent: Integer;
    VerticalPercent: Integer
);

implementation

uses
  Classes,
  Math;

procedure ExpandPanelBackground(
    Panel: TObjectGI;
    Background: TImageGI;
    HorizontalPercent: Integer;
    VerticalPercent: Integer
);
var
  PanelPosition, PanelSize, BackgroundSize: TPoint;
  PaddingX, PaddingY: Integer;
  Child, NextChild: TObjectGI;
begin
  // The background must share the panel's local coordinate system. Refuse to
  // resize a different subtree rather than moving unrelated controls.
  if (Panel = nil) or (Background = nil) or (Background.Parent <> Panel) then
    Exit;
  if (HorizontalPercent <= 0) and (VerticalPercent <= 0) then
    Exit;

  PanelPosition := Panel.LocalPosition;
  PanelSize := Panel.ClientSize;
  BackgroundSize := Background.ClientSize;
  // This panel is positioned at the right edge. Add width on its left side,
  // keeping the right border fixed and avoiding any off-screen overhang.
  PaddingX := Max(0, Round(PanelSize.X * HorizontalPercent / 100.0));
  // Keep the bottom edge fixed and add the extra height above the controls.
  PaddingY := Max(0, Round(PanelSize.Y * VerticalPercent / 100.0));
  if (PaddingX = 0) and (PaddingY = 0) then
    Exit;

  Panel.SetPosition(Classes.Point(PanelPosition.X - PaddingX, PanelPosition.Y - PaddingY));
  Panel.SetSize(Classes.Point(PanelSize.X + PaddingX, PanelSize.Y + PaddingY));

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

  // Use the original image dimensions: SetSize on the parent may already have
  // invoked the image's automatic geometry update.
  Background.SetPosition(Classes.Point(Background.LocalPosition.X, Background.LocalPosition.Y));
  Background.SetSize(
      Classes.Point(BackgroundSize.X + PaddingX, BackgroundSize.Y + PaddingY)
  );

  if Panel.Parent <> nil then
  begin
    Panel.Parent.UpdateAbsolutePosition;
    Panel.Parent.UpdateSubtreeHitBounds;
    Panel.Parent.Invalidate;
  end
  else
  begin
    Panel.UpdateAbsolutePosition;
    Panel.UpdateSubtreeHitBounds;
    Panel.Invalidate;
  end;
end;

end.
