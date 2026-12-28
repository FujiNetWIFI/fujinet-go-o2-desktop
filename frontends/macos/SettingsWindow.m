/*
 * O2SettingsWindow -- see SettingsWindow.h.
 *
 * Same keys and defaults as the other frontends' Preferences, so a machine
 * configured in one comes up the same in another. The analog stick, the
 * picture and the volume apply at once; the machine, the BIOS choices and the
 * host options power-cycle the console when the window closes.
 *
 * Copyright (C) 2026 Thomas Cherryhomes
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

#import "SettingsWindow.h"

#import "help/HelpWindow.h"

FUJI_SETTINGS_STORE(store, o2session);
FUJI_SETTINGS_PADS(pads, o2session);
FUJI_SETTINGS_ROMS(roms, o2session);

@implementation O2SettingsWindow {
    o2session *_session;
    NSTextField *_bios, *_font, *_voice;
    NSGridRow *_biosNote;
}

+ (NSArray<NSString *> *)paneNames
{
    return @[ @"Machine", @"ROMs", @"Display", @"Audio", @"Input", @"FujiNet" ];
}

- (instancetype)initWithSession:(o2session *)session
{
    self = [super initWithSession:session store:&store pads:&pads];
    if (!self) return nil;
    _session = session;
    return self;
}

- (NSButton *)helpButton { return O2HelpButton(nil); }
- (void)setHelpContext:(NSString *)context
{
    /* one Help topic covers both */
    if ([context isEqual:@"prefs/Audio"]) context = @"prefs/Display";
    O2SetHelpContext(self.window, context);
}

- (void)set:(NSString *)key value:(int)value
{
    if ([key isEqual:@"analog_joystick"]) {
        o2session_set_analog(_session, value);
        o2session_set_int(_session, "analog_joystick", value);
        return;
    }
    if ([key isEqual:@"volume"]) {
        o2session_set_volume(_session, value);
        return;
    }
    [super set:key value:value];
    if ([key isEqual:@"machine"]) [self refreshRoms];
}

/* ---- Machine ------------------------------------------------------------- */

- (void)refreshRoms
{
    [super refreshRoms];
    if (!self.built) return;
    const int machine = [self get:@"machine" fallback:O2_MACHINE_ODYSSEY2];
    const BOOL bios = o2session_have_bios(_session, machine) != 0;
    _bios.stringValue = bios ? @"Imported" : @"Not imported";
    _font.stringValue = o2session_have_font(_session, machine) ? @"Imported" : @"Not imported";
    _voice.stringValue = o2session_have_voice(_session) ? @"Imported" : @"Not imported";
    /* the G7400 does not start without its own BIOS: say so as it is picked */
    [FujiSettingsForm setNote:_biosNote text:
        bios ? @"The BIOS runs the console's own games."
        : machine == O2_MACHINE_VIDEOPAC_PLUS ? @"The Videopac+ G7400 needs its BIOS to start: import it in ROMs."
        : @"CONFIG and FujiNet apps run without the BIOS; games need it. Without the character "
          @"set, text is blank."];
    [self fitWindow];
}

- (NSView *)buildMachinePane
{
    FujiSettingsForm *form = [self form];
    [form addLabel:@"Console" control:[self popUp:FujiSettingsCountedNames(o2_machine_name, O2_MACHINE_COUNT)
                                              key:@"machine" fallback:O2_MACHINE_ODYSSEY2]];
    [form beginGroup];
    [form addLabel:nil control:[self box:@"Use the imported BIOS" key:@"use_bios" fallback:1]];
    [form addNote:@"Off, the app's own stand-in runs: CONFIG and FujiNet apps, but no games."];
    [form addLabel:nil control:[self box:@"The Voice in front of the cartridge" key:@"voice" fallback:0]];
    [form addNote:@"Needs The Voice's speech ROMs."];
    [form beginGroup];
    [form addNote:@"These apply with a power cycle when this window closes."];
    [form addHeading:@"ROMs for this machine"];
    _bios = [form addStatus:@"BIOS"];
    _font = [form addStatus:@"Character set"];
    _voice = [form addStatus:@"The Voice"];
    _biosNote = [form addNote:@""];
    return form;
}

/* ---- the others ---------------------------------------------------------- */

- (NSView *)buildRomsPane
{
    FujiSettingsForm *form = [self form];
    [form addNote:@"The console's BIOS, the video chip's character set and The Voice's speech ROMs are "
                  @"not part of the app. Import your own dumps from files, a zip or a folder; they are "
                  @"recognised by their checksums."];
    [form beginGroup];
    [self addRoms:&roms path:o2session_roms_path(_session) into:form];
    return form;
}

- (NSView *)buildDisplayPane
{
    FujiSettingsForm *form = [self form];
    [self addAspects:@[ @"TV (4:3)", @"Square pixels" ] key:@"aspect" smooth:@"smooth" into:form];
    [form addNote:@"These apply at once."];
    return form;
}

- (NSView *)buildAudioPane
{
    FujiSettingsForm *form = [self form];
    [self addVolumeInto:form];
    [form addNote:@"Applies at once."];
    [form beginGroup];
    [form addLabel:nil control:[self box:@"Enable audio" key:@"enable_audio" fallback:1]];
    [form addNote:@"Applies with a power cycle when this window closes."];
    return form;
}

- (NSView *)buildInputPane
{
    FujiSettingsForm *form = [self form];
    [form addLabel:nil control:[self box:@"Analog sticks steer too" key:@"analog_joystick" fallback:1]];
    [self addPads:@[ @"Automatic", @"Stick 1", @"Stick 2" ] label:@"Plays on" into:form];
    [form addNote:@"These apply at once."];
    [form beginGroup];
    [form addLabel:nil control:[self box:@"Enable gamepads" key:@"enable_gamepad" fallback:1]];
    [form addNote:@"Applies with a power cycle when this window closes."];
    [form beginGroup];
    [form addNote:@"Keys and gamepad buttons are mapped in the Controllers window."];
    return form;
}

- (NSView *)buildFujiNetPane
{
    FujiSettingsForm *form = [self form];
    [form addLabel:nil control:[self box:@"Enable FujiNet" key:@"enable_fujinet" fallback:1]];
    [form beginGroup];
    [self addExternal:@"127.0.0.1:11520" into:form];
    [form addNote:@"Where the other FujiNet listens: its [BOIP] port."];
    [form beginGroup];
    [form addNote:@"These apply with a power cycle when this window closes."];
    [form beginGroup];
    [self addWebUIInto:form];
    return form;
}

- (NSView *)buildPane:(NSString *)name
{
    if ([name isEqual:@"Machine"]) return [self buildMachinePane];
    if ([name isEqual:@"ROMs"]) return [self buildRomsPane];
    if ([name isEqual:@"Display"]) return [self buildDisplayPane];
    if ([name isEqual:@"Audio"]) return [self buildAudioPane];
    if ([name isEqual:@"Input"]) return [self buildInputPane];
    return [self buildFujiNetPane];
}
@end
