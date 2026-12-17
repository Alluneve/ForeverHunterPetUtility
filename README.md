# Forever Hunter Pet Utility

For WoW Forever 1.60.1. Install the ForeverHunterPetUtility folder under Interface/AddOns. Keep the folder name unchanged. Alluneve-Debug is optional.

Open **/fhpu** or use Settings > AddOns > Forever Hunter Pet Utility. Preferences and the food blacklist are account-wide. Feeding, Growl, Cower and pet alerts start enabled on a fresh install. Use /fhpu for a movable standalone window, or open the AddOns page for embedded controls. Both share the same settings and blacklist. Only one editor is visible at a time. Changes to protected controls wait until combat ends.

## Feeding

A downward happiness change opens a feeding prompt when suitable food exists. Logging in or changing pets establishes a baseline. A drop in combat waits until combat ends. Dismiss with X or feed once. The Feed Pet effect closes the prompt. **/fhputest** previews it even when happy. The button really does feed your pet.

The selector checks equipped bags including reagent slot 5. It retains the project's item-level priority bands, then prefers a lower vendor value and a smaller stack. The bands are estimates. Missing item metadata triggers a single retry after responses arrive. Bag changes are watched only while a prompt needs its target kept current.

With a pet summoned, drag food onto the grid or Shift-click it in your bags while the settings page is visible. Only food the active pet can eat can be added. Existing entries are preserved and can be removed without a pet. Right-click a blocked icon or drag it out to remove its ID. Scroll for additional rows. Edit out of combat. An entry covers all stacks, including items currently absent from your bags.

## Pet controls

- Call and Revive alerts use secure visibility rules. Right-click the Call icon to revive if the corpse disappeared. Mounted, dead and taxi states suppress alerts. The Lone Wolf preference checks spell 415370.
- Growl and Cower have independent checkboxes. Unchecked abilities are left alone. For enabled abilities, the following rules apply. An assigned tank or Main Tank anywhere in the group turns Growl autocast off and Cower on. Death and range of the assigned tank have no effect. Solo or without an assigned tank, Growl turns on and Cower off. Each ability is managed only if learned and autocastable, using the pet spellbook. Turning off both controls stops the tank checks.
- Confirmed Growl and Cower changes appear in white in the native UIErrorsFrame. Unchanged settings stay silent.
- The addon requests changes even during combat. If a change remains unconfirmed, a manual button is available out of combat. Alluneve-Debug logs the requested and immediately observed states.

Static review only. In-game verification is pending.
