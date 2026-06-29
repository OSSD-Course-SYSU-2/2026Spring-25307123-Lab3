import { DeviceAdapter, DeviceType } from '../utils/DeviceAdapter';

@Entry
@Component
struct Index {
  @State message: string = '多端部署演示';
  @State deviceInfo: string = '';

  aboutToAppear(): void {
    // 初始化设备适配器
    DeviceAdapter.initialize();
    this.updateDeviceInfo();
  }

  private updateDeviceInfo(): void {
    const deviceType = DeviceAdapter.getCurrentDeviceType();
    const deviceName = DeviceAdapter.getDeviceTypeName();
    const gridColumns = DeviceAdapter.getGridColumns();
    
    this.deviceInfo = `当前设备: ${deviceName}\n设备类型: ${deviceType}\n推荐列数: ${gridColumns}`;
  }

  build() {
    RelativeContainer() {
      // 标题
      Text(this.message)
        .id('title')
        .fontSize($r('app.float.font_size_title'))
        .fontWeight(FontWeight.Bold)
        .fontColor('#333333')
        .alignRules({
          top: { anchor: '__container__', align: VerticalAlign.Top },
          middle: { anchor: '__container__', align: HorizontalAlign.Center }
        })
        .margin({ top: 30 })

      // 设备信息显示
      Text(this.deviceInfo)
        .id('deviceInfo')
        .fontSize($r('app.float.font_size_content'))
        .fontColor('#666666')
        .textAlign(TextAlign.Center)
        .alignRules({
          center: { anchor: '__container__', align: VerticalAlign.Center },
          middle: { anchor: '__container__', align: HorizontalAlign.Center }
        })
        .padding($r('app.float.padding_standard'))
        .backgroundColor('#F5F5F5')
        .borderRadius(8)

      // 设备类型标识
      Text($r('app.string.device_type'))
        .id('deviceType')
        .fontSize($r('app.float.font_size_content'))
        .fontColor('#FFFFFF')
        .backgroundColor(DeviceAdapter.getValueByDevice('#007DFF', '#FF6B35', '#00C853'))
        .padding({ left: 16, right: 16, top: 8, bottom: 8 })
        .borderRadius(20)
        .alignRules({
          bottom: { anchor: '__container__', align: VerticalAlign.Bottom },
          middle: { anchor: '__container__', align: HorizontalAlign.Center }
        })
        .margin({ bottom: 50 })

      // 示例按钮
      Button('查看详情')
        .id('detailButton')
        .fontSize($r('app.float.font_size_content'))
        .height($r('app.float.button_height'))
        .width(DeviceAdapter.getValueByDevice('80%', '60%', '90%'))
        .backgroundColor('#007DFF')
        .alignRules({
          bottom: { anchor: 'deviceType', align: VerticalAlign.Top },
          middle: { anchor: '__container__', align: HorizontalAlign.Center }
        })
        .margin({ bottom: 20 })
        .onClick(() => {
          this.message = DeviceAdapter.getValueByDevice('手机端详情', '平板端详情', '手表端详情');
        })
    }
    .height('100%')
    .width('100%')
    .backgroundColor('#FFFFFF')
  }
}
