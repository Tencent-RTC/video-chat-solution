package io.trtc.uikit.demo

import android.app.Application
import io.trtc.tuikit.atomicx.theme.Theme
import io.trtc.tuikit.atomicx.theme.ThemeStore

class App : Application() {

    override fun onCreate() {
        super.onCreate()
        // 主题适配 videochat：浅色主题 + 品牌粉色主色调
        ThemeStore.shared(this).setTheme(Theme.lightTheme(this))
        ThemeStore.shared(this).setPrimaryColor(VIDEOCHAT_PRIMARY_COLOR)
    }

    private companion object {
        // videochat 品牌色：取粉紫渐变中间偏紫的色调，稍深
        const val VIDEOCHAT_PRIMARY_COLOR = "#C026D3"
    }
}
