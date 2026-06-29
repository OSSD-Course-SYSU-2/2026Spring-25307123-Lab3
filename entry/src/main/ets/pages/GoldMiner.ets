// entry/src/main/ets/pages/GoldMiner.ets

// 物品类型枚举
enum ItemType {
  GOLD_SMALL = 'gold_small',    // 小金块
  GOLD_MEDIUM = 'gold_medium',  // 中金块
  GOLD_LARGE = 'gold_large',    // 大金块
  DIAMOND = 'diamond',          // 钻石
  ROCK = 'rock'                 // 石头
}

// 物品配置接口
interface GameItem {
  x: number          // X坐标
  y: number          // Y坐标
  type: ItemType     // 类型
  value: number      // 分值
  weight: number     // 重量（影响收回速度）
  width: number      // 宽度
  height: number     // 高度
  caught: boolean    // 是否被抓取
}

// 钩子状态
enum HookState {
  SWINGING = 'swinging',   // 摆动中
  EXTENDING = 'extending', // 伸出中
  RETRACTING = 'retracting' // 收回中
}

@Entry
@Component
struct GoldMiner {
  // Canvas上下文
  private settings: RenderingContextSettings = new RenderingContextSettings(true)
  private context: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings)

  // 游戏状态
  @State gameStarted: boolean = false
  @State gameOver: boolean = false
  @State score: number = 0
  @State targetScore: number = 500
  @State level: number = 1
  @State timeLeft: number = 60
  @State canvasWidth: number = 0
  @State canvasHeight: number = 0

  // 钩子相关
  @State hookAngle: number = 0          // 钩子角度（弧度）
  @State hookLength: number = 50        // 钩子长度
  @State hookState: HookState = HookState.SWINGING
  @State swingDirection: number = 1     // 摆动方向 1右 -1左
  @State swingSpeed: number = 0.03      // 摆动速度
  @State extendSpeed: number = 5        // 伸出速度
  @State retractSpeed: number = 3       // 收回速度

  // 矿工位置
  private minerX: number = 0
  private minerY: number = 60

  // 游戏物品
  @State items: GameItem[] = []

  // 当前抓取的物品
  private caughtItem: GameItem | null = null

  // 定时器ID
  private gameTimer: number = -1
  private swingTimer: number = -1

  // 常量
  private readonly MIN_ANGLE: number = -Math.PI / 3  // 最左角度
  private readonly MAX_ANGLE: number = Math.PI / 3   // 最右角度
  private readonly MIN_HOOK_LENGTH: number = 50      // 最小钩长
  private readonly MAX_HOOK_LENGTH: number = 400     // 最大钩长

  // 初始化游戏
  private initGame(): void {
    this.score = 0
    this.timeLeft = 60
    this.level = 1
    this.targetScore = 500
    this.gameOver = false
    this.gameStarted = true
    this.hookAngle = 0
    this.hookLength = 50
    this.hookState = HookState.SWINGING
    this.caughtItem = null

    // 生成物品
    this.generateItems()

    // 启动游戏定时器
    this.startGameTimer()
    this.startSwingTimer()
  }

  // 生成游戏物品
  private generateItems(): void {
    this.items = []
    const groundY = 150 // 地面Y坐标

    // 生成物品的辅助函数
    const addItem = (type: ItemType, x: number, y: number) => {
      let value = 0
      let weight = 1
      let width = 30
      let height = 30

      switch (type) {
        case ItemType.GOLD_SMALL:
          value = 50
          weight = 1
          width = 25
          height = 25
          break
        case ItemType.GOLD_MEDIUM:
          value = 100
          weight = 2
          width = 35
          height = 35
          break
        case ItemType.GOLD_LARGE:
          value = 200
          weight = 3
          width = 45
          height = 45
          break
        case ItemType.DIAMOND:
          value = 300
          weight = 1
          width = 25
          height = 25
          break
        case ItemType.ROCK:
          value = 10
          weight = 4
          width = 40
          height = 35
          break
      }

      this.items.push({
        x, y, type, value, weight, width, height, caught: false
      })
    }

    // 随机生成物品
    const types = [
      ItemType.GOLD_SMALL, ItemType.GOLD_SMALL, ItemType.GOLD_SMALL,
      ItemType.GOLD_MEDIUM, ItemType.GOLD_MEDIUM,
      ItemType.GOLD_LARGE,
      ItemType.DIAMOND, ItemType.DIAMOND,
      ItemType.ROCK, ItemType.ROCK, ItemType.ROCK
    ]

    // 在不同深度放置物品
    for (let i = 0; i < 15; i++) {
      const type = types[Math.floor(Math.random() * types.length)]
      const x = 50 + Math.random() * (this.canvasWidth - 100)
      const y = groundY + 50 + Math.random() * (this.canvasHeight - groundY - 100)

      // 检查是否与已有物品重叠
      let overlap = false
      for (const item of this.items) {
        const dx = Math.abs(x - item.x)
        const dy = Math.abs(y - item.y)
        if (dx < 50 && dy < 50) {
          overlap = true
          break
        }
      }

      if (!overlap) {
        addItem(type, x, y)
      }
    }
  }

  // 启动游戏计时器
  private startGameTimer(): void {
    this.gameTimer = setInterval(() => {
      if (this.timeLeft > 0) {
        this.timeLeft--
        this.drawGame()
      } else {
        this.endGame()
      }
    }, 1000)
  }

  // 启动摆动计时器
  private startSwingTimer(): void {
    this.swingTimer = setInterval(() => {
      this.updateHook()
      this.drawGame()
    }, 16) // 约60fps
  }

  // 更新钩子状态
  private updateHook(): void {
    if (this.hookState === HookState.SWINGING) {
      // 摆动
      this.hookAngle += this.swingSpeed * this.swingDirection

      // 到达边界时反向
      if (this.hookAngle >= this.MAX_ANGLE) {
        this.hookAngle = this.MAX_ANGLE
        this.swingDirection = -1
      } else if (this.hookAngle <= this.MIN_ANGLE) {
        this.hookAngle = this.MIN_ANGLE
        this.swingDirection = 1
      }
    } else if (this.hookState === HookState.EXTENDING) {
      // 伸出
      this.hookLength += this.extendSpeed

      // 检查是否抓到物品
      const hookX = this.minerX + Math.sin(this.hookAngle) * this.hookLength
      const hookY = this.minerY + Math.cos(this.hookAngle) * this.hookLength

      for (const item of this.items) {
        if (!item.caught && this.checkCollision(hookX, hookY, item)) {
          item.caught = true
          this.caughtItem = item
          this.hookState = HookState.RETRACTING
          this.retractSpeed = 8 / item.weight // 重量影响收回速度
          break
        }
      }

      // 到达最大长度或边界
      if (this.hookLength >= this.MAX_HOOK_LENGTH ||
        hookX < 0 || hookX > this.canvasWidth ||
        hookY > this.canvasHeight) {
        this.hookState = HookState.RETRACTING
      }
    } else if (this.hookState === HookState.RETRACTING) {
      // 收回
      this.hookLength -= this.retractSpeed

      // 收回完成
      if (this.hookLength <= this.MIN_HOOK_LENGTH) {
        this.hookLength = this.MIN_HOOK_LENGTH
        this.hookState = HookState.SWINGING

        // 如果抓到了物品
        if (this.caughtItem) {
          this.score += this.caughtItem.value
          // 从列表中移除
          this.items = this.items.filter(item => item !== this.caughtItem)
          this.caughtItem = null

          // 检查是否过关
          if (this.score >= this.targetScore) {
            this.nextLevel()
          }
        }
      }
    }
  }

  // 碰撞检测
  private checkCollision(hookX: number, hookY: number, item: GameItem): boolean {
    const dx = Math.abs(hookX - item.x)
    const dy = Math.abs(hookY - item.y)
    return dx < item.width / 2 && dy < item.height / 2
  }

  // 下一关
  private nextLevel(): void {
    this.level++
    this.targetScore += 300
    this.timeLeft = 60
    this.generateItems()
  }

  // 结束游戏
  private endGame(): void {
    this.gameOver = true
    this.gameStarted = false
    this.clearTimers()
  }

  // 清除定时器
  private clearTimers(): void {
    if (this.gameTimer !== -1) {
      clearInterval(this.gameTimer)
      this.gameTimer = -1
    }
    if (this.swingTimer !== -1) {
      clearInterval(this.swingTimer)
      this.swingTimer = -1
    }
  }

  // 点击屏幕
  private onTap(): void {
    if (!this.gameStarted || this.gameOver) return

    if (this.hookState === HookState.SWINGING) {
      this.hookState = HookState.EXTENDING
    }
  }

  // 绘制游戏
  private drawGame(): void {
    if (this.canvasWidth <= 0 || this.canvasHeight <= 0) return

    const ctx = this.context

    // 清空画布
    ctx.clearRect(0, 0, this.canvasWidth, this.canvasHeight)

    // 绘制背景
    this.drawBackground(ctx)

    // 绘制物品
    this.drawItems(ctx)

    // 绘制矿工
    this.drawMiner(ctx)

    // 绘制钩子
    this.drawHook(ctx)

    // 绘制UI
    this.drawUI(ctx)
  }

  // 绘制背景
  private drawBackground(ctx: CanvasRenderingContext2D): void {
    // 天空渐变
    const skyGradient = ctx.createLinearGradient(0, 0, 0, 150)
    skyGradient.addColorStop(0, '#87CEEB')
    skyGradient.addColorStop(1, '#E0F6FF')
    ctx.fillStyle = skyGradient
    ctx.fillRect(0, 0, this.canvasWidth, 150)

    // 地面渐变
    const groundGradient = ctx.createLinearGradient(0, 150, 0, this.canvasHeight)
    groundGradient.addColorStop(0, '#8B4513')
    groundGradient.addColorStop(0.3, '#654321')
    groundGradient.addColorStop(1, '#3D2314')
    ctx.fillStyle = groundGradient
    ctx.fillRect(0, 150, this.canvasWidth, this.canvasHeight - 150)

    // 地面线
    ctx.strokeStyle = '#5D4037'
    ctx.lineWidth = 3
    ctx.beginPath()
    ctx.moveTo(0, 150)
    ctx.lineTo(this.canvasWidth, 150)
    ctx.stroke()
  }

  // 绘制物品
  private drawItems(ctx: CanvasRenderingContext2D): void {
    for (const item of this.items) {
      if (item.caught) continue

      ctx.save()
      ctx.translate(item.x, item.y)

      switch (item.type) {
        case ItemType.GOLD_SMALL:
        case ItemType.GOLD_MEDIUM:
        case ItemType.GOLD_LARGE:
          // 金块
          ctx.fillStyle = '#FFD700'
          ctx.strokeStyle = '#DAA520'
          ctx.lineWidth = 2
          ctx.beginPath()
          ctx.moveTo(-item.width/2, -item.height/2)
          ctx.lineTo(item.width/2, -item.height/2)
          ctx.lineTo(item.width/2, item.height/2)
          ctx.lineTo(-item.width/2, item.height/2)
          ctx.closePath()
          ctx.fill()
          ctx.stroke()
          // 光泽
          ctx.fillStyle = 'rgba(255, 255, 255, 0.3)'
          ctx.beginPath()
          ctx.moveTo(-item.width/2, -item.height/2)
          ctx.lineTo(0, -item.height/2)
          ctx.lineTo(0, 0)
          ctx.lineTo(-item.width/2, 0)
          ctx.closePath()
          ctx.fill()
          break

        case ItemType.DIAMOND:
          // 钻石
          ctx.fillStyle = '#00CED1'
          ctx.strokeStyle = '#008B8B'
          ctx.lineWidth = 2
          ctx.beginPath()
          ctx.moveTo(0, -item.height/2)
          ctx.lineTo(item.width/2, 0)
          ctx.lineTo(0, item.height/2)
          ctx.lineTo(-item.width/2, 0)
          ctx.closePath()
          ctx.fill()
          ctx.stroke()
          // 光泽
          ctx.fillStyle = 'rgba(255, 255, 255, 0.5)'
          ctx.beginPath()
          ctx.moveTo(0, -item.height/2)
          ctx.lineTo(item.width/4, -item.height/4)
          ctx.lineTo(0, 0)
          ctx.lineTo(-item.width/4, -item.height/4)
          ctx.closePath()
          ctx.fill()
          break

        case ItemType.ROCK:
          // 石头
          ctx.fillStyle = '#808080'
          ctx.strokeStyle = '#696969'
          ctx.lineWidth = 2
          ctx.beginPath()
          ctx.ellipse(0, 0, item.width/2, item.height/2, 0, 0, Math.PI * 2)
          ctx.fill()
          ctx.stroke()
          break
      }

      ctx.restore()
    }
  }

  // 绘制矿工
  private drawMiner(ctx: CanvasRenderingContext2D): void {
    ctx.save()
    ctx.translate(this.minerX, this.minerY)

    // 身体
    ctx.fillStyle = '#FF6B6B'
    ctx.beginPath()
    ctx.arc(0, 0, 25, 0, Math.PI * 2)
    ctx.fill()

    // 头
    ctx.fillStyle = '#FFE4C4'
    ctx.beginPath()
    ctx.arc(0, -15, 15, 0, Math.PI * 2)
    ctx.fill()

    // 帽子
    ctx.fillStyle = '#FFD700'
    ctx.beginPath()
    ctx.arc(0, -25, 12, Math.PI, 0)
    ctx.fill()

    ctx.restore()
  }

  // 绘制钩子
  private drawHook(ctx: CanvasRenderingContext2D): void {
    const hookX = this.minerX + Math.sin(this.hookAngle) * this.hookLength
    const hookY = this.minerY + Math.cos(this.hookAngle) * this.hookLength

    // 绳子
    ctx.strokeStyle = '#8B4513'
    ctx.lineWidth = 3
    ctx.beginPath()
    ctx.moveTo(this.minerX, this.minerY + 25)
    ctx.lineTo(hookX, hookY)
    ctx.stroke()

    // 钩子
    ctx.fillStyle = '#C0C0C0'
    ctx.strokeStyle = '#808080'
    ctx.lineWidth = 2
    ctx.beginPath()
    ctx.arc(hookX, hookY, 8, 0, Math.PI * 2)
    ctx.fill()
    ctx.stroke()

    // 如果抓到了物品，绘制在钩子位置
    if (this.caughtItem) {
      ctx.save()
      ctx.translate(hookX, hookY + 15)

      ctx.fillStyle = this.caughtItem.type === ItemType.DIAMOND ? '#00CED1' : '#FFD700'
      ctx.beginPath()
      ctx.arc(0, 0, this.caughtItem.width / 2, 0, Math.PI * 2)
      ctx.fill()

      ctx.restore()
    }
  }

  // 绘制UI
  private drawUI(ctx: CanvasRenderingContext2D): void {
    // 分数
    ctx.font = 'bold 24px sans-serif'
    ctx.fillStyle = '#FFFFFF'
    ctx.textAlign = 'left'
    ctx.fillText(`分数: ${this.score}`, 20, 40)

    // 目标分数
    ctx.font = '18px sans-serif'
    ctx.fillStyle = '#FFD700'
    ctx.fillText(`目标: ${this.targetScore}`, 20, 70)

    // 时间
    ctx.font = 'bold 24px sans-serif'
    ctx.fillStyle = this.timeLeft <= 10 ? '#FF0000' : '#FFFFFF'
    ctx.textAlign = 'right'
    ctx.fillText(`时间: ${this.timeLeft}s`, this.canvasWidth - 20, 40)

    // 关卡
    ctx.font = '18px sans-serif'
    ctx.fillStyle = '#00FF00'
    ctx.fillText(`第 ${this.level} 关`, this.canvasWidth - 20, 70)
  }

  // 生命周期
  aboutToDisappear(): void {
    this.clearTimers()
  }

  // 组件构建
  build() {
    Stack() {
      Canvas(this.context)
        .width('100%')
        .height('100%')
        .onReady(() => {
          // 获取Canvas尺寸
          this.canvasWidth = this.context.width
          this.canvasHeight = this.context.height
          // 初始化矿工位置为画布中心
          this.minerX = this.canvasWidth / 2
          // 初始绘制
          this.drawGame()
        })
        .onClick(() => {
          this.onTap()
        })

      // 游戏开始界面
      if (!this.gameStarted) {
        Column() {
          Text('黄金矿工')
            .fontSize(48)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFD700')
            .margin({ bottom: 30 })

          Text(`第 ${this.level} 关`)
            .fontSize(24)
            .fontColor('#FFFFFF')
            .margin({ bottom: 20 })

          Text(`目标分数: ${this.targetScore}`)
            .fontSize(20)
            .fontColor('#FFFFFF')
            .margin({ bottom: 40 })

          Button('开始游戏')
            .fontSize(24)
            .width(200)
            .height(60)
            .backgroundColor('#4CAF50')
            .onClick(() => {
              this.initGame()
            })
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .backgroundColor('rgba(0, 0, 0, 0.7)')
      }

      // 游戏结束界面
      if (this.gameOver) {
        Column() {
          Text('游戏结束')
            .fontSize(48)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FF0000')
            .margin({ bottom: 30 })

          Text(`最终得分: ${this.score}`)
            .fontSize(32)
            .fontColor('#FFD700')
            .margin({ bottom: 20 })

          if (this.score >= this.targetScore) {
            Text('恭喜过关！')
              .fontSize(24)
              .fontColor('#00FF00')
              .margin({ bottom: 40 })
          } else {
            Text('未达到目标分数')
              .fontSize(24)
              .fontColor('#FFFFFF')
              .margin({ bottom: 40 })
          }

          Button('重新开始')
            .fontSize(24)
            .width(200)
            .height(60)
            .backgroundColor('#4CAF50')
            .onClick(() => {
              this.initGame()
            })
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .backgroundColor('rgba(0, 0, 0, 0.8)')
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#1a1a1a')
  }
}