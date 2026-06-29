/**
 * 设备类型枚举
 */
export enum DeviceType {
  PHONE = 'phone',
  TABLET = 'tablet',
  WEARABLE = 'wearable',
  DEFAULT = 'default'
}

/**
 * 屏幕信息接口
 */
export interface DisplayInfo {
  width: number;
  height: number;
}

/**
 * 设备适配工具类
 * 用于获取当前设备类型和进行设备相关的适配
 */
export class DeviceAdapter {
  private static currentDeviceType: DeviceType = DeviceType.DEFAULT;

  /**
   * 初始化设备类型
   * 应在应用启动时调用
   */
  static initialize(): void {
    // 通过设备屏幕宽度判断设备类型
    const display = DeviceAdapter.getDisplayInfo();
    const width = display.width;

    if (width < 300) {
      // 宽度小于300认为是手表设备
      DeviceAdapter.currentDeviceType = DeviceType.WEARABLE;
    } else if (width < 600) {
      // 宽度在300-600之间认为是手机设备
      DeviceAdapter.currentDeviceType = DeviceType.PHONE;
    } else {
      // 宽度大于600认为是平板设备
      DeviceAdapter.currentDeviceType = DeviceType.TABLET;
    }
  }

  /**
   * 获取当前设备类型
   */
  static getCurrentDeviceType(): DeviceType {
    if (DeviceAdapter.currentDeviceType === DeviceType.DEFAULT) {
      DeviceAdapter.initialize();
    }
    return DeviceAdapter.currentDeviceType;
  }

  /**
   * 判断是否为手机设备
   */
  static isPhone(): boolean {
    return DeviceAdapter.getCurrentDeviceType() === DeviceType.PHONE;
  }

  /**
   * 判断是否为平板设备
   */
  static isTablet(): boolean {
    return DeviceAdapter.getCurrentDeviceType() === DeviceType.TABLET;
  }

  /**
   * 判断是否为手表设备
   */
  static isWearable(): boolean {
    return DeviceAdapter.getCurrentDeviceType() === DeviceType.WEARABLE;
  }

  /**
   * 根据设备类型返回不同的值
   * @param phoneValue 手机端值
   * @param tabletValue 平板端值
   * @param wearableValue 手表端值
   */
  static getValueByDevice<T>(phoneValue: T, tabletValue: T, wearableValue: T): T {
    const deviceType = DeviceAdapter.getCurrentDeviceType();
    switch (deviceType) {
      case DeviceType.PHONE:
        return phoneValue;
      case DeviceType.TABLET:
        return tabletValue;
      case DeviceType.WEARABLE:
        return wearableValue;
      default:
        return phoneValue;
    }
  }

  /**
   * 获取设备屏幕信息
   */
  private static getDisplayInfo(): DisplayInfo {
    // 这里使用默认值，实际应用中应该通过 @ohos.display 获取真实屏幕信息
    // 由于示例项目可能没有相关权限，这里提供默认实现
    try {
      // 实际项目中应该使用以下代码：
      // import display from '@ohos.display';
      // const displayInfo = display.getDefaultDisplaySync();
      // const result: DisplayInfo = { width: displayInfo.width, height: displayInfo.height };
      // return result;
      
      // 默认返回手机屏幕尺寸
      const defaultDisplay: DisplayInfo = { width: 360, height: 640 };
      return defaultDisplay;
    } catch (error) {
      console.error('获取屏幕信息失败:', error);
      const errorDisplay: DisplayInfo = { width: 360, height: 640 };
      return errorDisplay;
    }
  }

  /**
   * 获取设备类型名称
   */
  static getDeviceTypeName(): string {
    const deviceType = DeviceAdapter.getCurrentDeviceType();
    switch (deviceType) {
      case DeviceType.PHONE:
        return '手机';
      case DeviceType.TABLET:
        return '平板';
      case DeviceType.WEARABLE:
        return '手表';
      default:
        return '默认设备';
    }
  }

  /**
   * 获取推荐的列数（用于网格布局）
   */
  static getGridColumns(): number {
    return DeviceAdapter.getValueByDevice(2, 3, 1);
  }

  /**
   * 获取推荐的列表项高度
   */
  static getListItemHeight(): number {
    return DeviceAdapter.getValueByDevice(80, 100, 60);
  }
}
