
    local function IsCursorOnBackdrop()
        if not WindowFocused or GuiService.MenuIsOpen or not InputService.MouseEnabled
            or InputService.PreferredInput ~= Enum.PreferredInput.KeyboardAndMouse
            or not Library:IsMouseOverFrame(BackdropFrame) then
            return false;
        end;

        for _, Object in ipairs(CoreGui:GetGuiObjectsAtPosition(Mouse.X, Mouse.Y)) do
            if Object:IsDescendantOf(ScreenGui) and Object ~= Library.NotificationArea
                and Object.ZIndex >= 0 and not Object:IsDescendantOf(BackdropFrame) then
                return false;
            end;
        end;

        return true;
    end;

    local Snowflakes = {};
    local MAX_SNOW = 75;

    for i = 1, MAX_SNOW do
        local SizePx = math.random(3, 7);
        local Flake = Library:Create('Frame', {
            AnchorPoint = Vector2.new(0.5, 0.5);
            BackgroundColor3 = (i % 3 == 0) and Color3.fromHex('#fff1f0') or Color3.new(1, 1, 1);
            BackgroundTransparency = 1;
            BorderSizePixel = 0;
            Size = UDim2.fromOffset(SizePx, SizePx);
            Visible = false;
            ZIndex = 0;
            Parent = BackdropFrame;
        });
        Library:Create('UICorner', {
            CornerRadius = UDim.new(1, 0);
            Parent = Flake;
        });

        table.insert(Snowflakes, {
            Frame = Flake;
            X = math.random();
            Y = math.random();
            Speed = math.random(40, 100) / 1000;
            SwayFreq = math.random(12, 28) / 10;
            SwayAmp = math.random(10, 26) / 1000;
            Phase = math.random() * math.pi * 2;
            BaseAlpha = math.random(55, 95) / 100;
        });
    end;

    local function UpdateBackdropTheme()
        local Theme = Library.Themes[Library.CurrentTheme];
        local IsXmas = (Library.CurrentTheme == 'Xmas');
        HasCursorGlow = Theme and Theme.CursorGlow == true;
        if not HasCursorGlow then
            CursorGlow.Visible = false;
            GlowAlpha = 0;
        end;
        for _, Flake in next, Snowflakes do
            Flake.Frame.Visible = IsXmas;
        end;
    end;

    Library.UpdateBackdropTheme = UpdateBackdropTheme;
    UpdateBackdropTheme();

    local BackdropClock = 0;
    Library:GiveSignal(RenderStepped:Connect(function(Delta)
        if not BackdropFrame.Visible or not ScreenGui.Enabled then
            CursorGlow.Visible = false;
            GlowAlpha = 0;
            return;
        end;

        BackdropClock = BackdropClock + Delta;

        if BackdropAlpha < BackdropTargetAlpha then
            BackdropAlpha = math.min(BackdropTargetAlpha, BackdropAlpha + Delta * BackdropFadeSpeed);
        elseif BackdropAlpha > BackdropTargetAlpha then
            BackdropAlpha = math.max(BackdropTargetAlpha, BackdropAlpha - Delta * BackdropFadeSpeed);
        end;

        if HasCursorGlow then
            local ShowGlow = BackdropTargetAlpha > 0 and IsCursorOnBackdrop();
            local ReduceMotion = GuiService.ReducedMotionEnabled;

            if ShowGlow then
                local Target = Vector2.new(Mouse.X, Mouse.Y) - BackdropFrame.AbsolutePosition;
                if GlowAlpha <= 0.005 or ReduceMotion then
                    GlowPosition = Target;
                else
                    GlowPosition = GlowPosition:Lerp(Target, 1 - math.exp(-20 * Delta));
                end;
            end;

            local TargetAlpha = ShowGlow and 1 or 0;
            local FadeRate = ShowGlow and 12 or 22;
            GlowAlpha = GlowAlpha + (TargetAlpha - GlowAlpha) * (1 - math.exp(-FadeRate * Delta));

            CursorGlow.Visible = GlowAlpha * BackdropAlpha > 0.005;
            if CursorGlow.Visible then
                local Pulse = ReduceMotion and 0 or math.sin(BackdropClock * 2.2);
                local Diameter = 340 + 18 * Pulse;
                CursorGlow.Position = UDim2.fromOffset(GlowPosition.X, GlowPosition.Y);
                CursorGlow.Size = UDim2.fromOffset(Diameter, Diameter);
                CursorGlow.BackgroundTransparency = 1 - GlowAlpha * BackdropAlpha * (0.92 + 0.06 * Pulse);
            end;
        elseif Library.CurrentTheme == 'Xmas' and BackdropAlpha > 0.001 then
            for _, Flake in next, Snowflakes do
                Flake.Y = Flake.Y + Flake.Speed * Delta;
                if Flake.Y > 1.02 then
                    Flake.Y = -0.02;
                    Flake.X = math.random();
                end;
                local SwayX = Flake.X + math.sin(BackdropClock * Flake.SwayFreq + Flake.Phase) * Flake.SwayAmp;
                Flake.Frame.Position = UDim2.fromScale(SwayX, Flake.Y);
                Flake.Frame.BackgroundTransparency = 1 - (Flake.BaseAlpha * BackdropAlpha);
            end;
        end;
    end));

    local TransparencyCache = {};
    local Toggled = false;
    local FadeToken = 0;

    function Library:Toggle()
        local FadeTime = Config.MenuFadeTime;
        FadeToken = FadeToken + 1;
        local CurrentToken = FadeToken;

        Toggled = (not Toggled);
        ModalElement.Modal = Toggled;
        BackdropFadeSpeed = 1 / math.max(0.05, FadeTime);
        BackdropTargetAlpha = Toggled and 1 or 0;

        if Toggled then
            Outer.Visible = true;
            BackdropFrame.Visible = true;
            UpdateBackdropTheme();
        end;

        Library.Toggled = Toggled;
        InputService.MouseIconEnabled = true;

        local FadeTweenInfo = TweenInfo.new(FadeTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out);
        TweenService:Create(BackdropFrame, FadeTweenInfo, {
            BackgroundTransparency = Toggled and 0.45 or 1;
        }):Play();

        local FadeTargets = Outer:GetDescendants();
        table.insert(FadeTargets, 1, Outer);

        for _, Desc in next, FadeTargets do
            if Desc:GetAttribute('ToggleElement') then
                if Desc.Visible then
                    local Prop = Desc:IsA('ImageLabel') and 'ImageTransparency' or 'BackgroundTransparency';
                    if Toggled then
                        Desc[Prop] = 1;
                        TweenService:Create(Desc, FadeTweenInfo, { [Prop] = 0 }):Play();
                    else
                        TweenService:Create(Desc, FadeTweenInfo, { [Prop] = 1 }):Play();
                    end;
                end;
                continue;
            end;

            local Properties = {};

            if Desc:IsA('ImageLabel') then
                table.insert(Properties, 'ImageTransparency');
                table.insert(Properties, 'BackgroundTransparency');
            elseif Desc:IsA('TextLabel') or Desc:IsA('TextBox') then
                table.insert(Properties, 'TextTransparency');
            elseif Desc:IsA('Frame') or Desc:IsA('ScrollingFrame') then
                table.insert(Properties, 'BackgroundTransparency');
            elseif Desc:IsA('UIStroke') then
                table.insert(Properties, 'Transparency');
            end;

            local Cache = TransparencyCache[Desc];

            if (not Cache) then
                Cache = {};
                TransparencyCache[Desc] = Cache;
            end;

            for _, Prop in next, Properties do
                local WasCached = (Cache[Prop] ~= nil);
                if not WasCached then
                    Cache[Prop] = Desc[Prop];
                end;
