/*
 * O2SettingsWindow -- the Settings window: Machine, ROMs, Display, Audio,
 * Input and FujiNet. See SettingsWindow.m, and settings/ for what every
 * machine shares.
 *
 * Copyright (C) 2026 Thomas Cherryhomes
 * SPDX-License-Identifier: GPL-3.0-or-later
 */
#pragma once

#import "settings/SettingsPanes.h"

#include "o2session.h"

@interface O2SettingsWindow : FujiSettingsPanes
- (instancetype)initWithSession:(o2session *)session;
@end
