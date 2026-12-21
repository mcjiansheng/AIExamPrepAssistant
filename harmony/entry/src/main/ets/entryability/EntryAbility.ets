import { AbilityConstant, UIAbility, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';
import { prefs } from '../store/Prefs';
import { appearance, session, setupClient, ui } from '../store/Stores';

const DOMAIN = 0x0000;

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    prefs.init(this.context);
    setupClient();
    session.load();
    ui.load();
    appearance.load();
    hilog.info(DOMAIN, 'fullgrid', 'Ability onCreate');
  }

  onDestroy(): void {
    hilog.info(DOMAIN, 'fullgrid', 'Ability onDestroy');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        hilog.error(DOMAIN, 'fullgrid', 'Failed to load the content. Cause: %{public}s', JSON.stringify(err));
        return;
      }
      hilog.info(DOMAIN, 'fullgrid', 'Succeeded in loading the content.');
    });
  }

  onWindowStageDestroy(): void {
    hilog.info(DOMAIN, 'fullgrid', 'Ability onWindowStageDestroy');
  }

  onForeground(): void {
    hilog.info(DOMAIN, 'fullgrid', 'Ability onForeground');
  }

  onBackground(): void {
    hilog.info(DOMAIN, 'fullgrid', 'Ability onBackground');
  }
}
