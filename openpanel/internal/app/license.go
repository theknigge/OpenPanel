package app

// IsEnterprise is always true in this fork: the license server check and the feature gating are removed (written permission from the upstream author)
func (a *App) IsEnterprise() bool {
	return true
}

// LicenseCheckPasses is kept so the auth middleware stays wired, it never blocks
func (a *App) LicenseCheckPasses() bool {
	return true
}
