// Tarcza Kurier - GTR 3 Pro (Zepp OS 1.0). Kazdy widget w try/catch, zeby jeden blad nie zepsul calej tarczy.
const D = ['d_0.png','d_1.png','d_2.png','d_3.png','d_4.png','d_5.png','d_6.png','d_7.png','d_8.png','d_9.png']
const BIG = ['big_0.png','big_1.png','big_2.png','big_3.png','big_4.png','big_5.png','big_6.png','big_7.png','big_8.png','big_9.png']
const SEC = ['sec_0.png','sec_1.png','sec_2.png','sec_3.png','sec_4.png','sec_5.png','sec_6.png','sec_7.png','sec_8.png','sec_9.png']
const WEEK = ['week_0.png','week_1.png','week_2.png','week_3.png','week_4.png','week_5.png','week_6.png']
const RING = ['ring_0.png','ring_1.png','ring_2.png','ring_3.png','ring_4.png','ring_5.png','ring_6.png','ring_7.png','ring_8.png','ring_9.png','ring_10.png','ring_11.png','ring_12.png','ring_13.png','ring_14.png','ring_15.png','ring_16.png','ring_17.png','ring_18.png','ring_19.png']
const NORMAL = hmUI.show_level.ONLY_NORMAL
const AOD = hmUI.show_level.ONLY_AOD
function safe(name, fn) { try { return fn() } catch (e) { console.log('widget ' + name + ' blad: ' + e) } }
function txt(name, o) {
  return safe(name, () => hmUI.createWidget(hmUI.widget.TEXT_IMG, Object.assign({
    font_array: D, h_space: 0, align_h: hmUI.align.LEFT, show_level: NORMAL }, o)))
}
let courier = null, frame = 0, tm = null
WatchFace({
  build() {
    safe('bg', () => hmUI.createWidget(hmUI.widget.IMG, { x: 0, y: 0, w: 480, h: 480, src: 'bg.png', show_level: NORMAL }))
    safe('ring', () => hmUI.createWidget(hmUI.widget.IMG_LEVEL, { x: 0, y: 0, image_array: RING, image_length: 20, type: hmUI.data_type.BATTERY, show_level: NORMAL }))
    safe('colon', () => hmUI.createWidget(hmUI.widget.IMG, { x: 199, y: 156, src: 'colon.png', show_level: NORMAL }))
    safe('time', () => hmUI.createWidget(hmUI.widget.IMG_TIME, {
      hour_zero: 1, hour_startX: 67, hour_startY: 156, hour_array: BIG, hour_space: 0, hour_align: hmUI.align.LEFT,
      minute_zero: 1, minute_startX: 221, minute_startY: 156, minute_array: BIG, minute_space: 0, minute_align: hmUI.align.LEFT,
      second_zero: 1, second_startX: 359, second_startY: 212, second_array: SEC, second_space: 0, second_align: hmUI.align.LEFT,
      show_level: NORMAL }))
    safe('date', () => hmUI.createWidget(hmUI.widget.IMG_WEEK, { x: 155, y: 122, week_en: WEEK, week_tc: WEEK, week_sc: WEEK, show_level: NORMAL }))
    safe('day', () => hmUI.createWidget(hmUI.widget.IMG_DATE, { day_startX: 219, day_startY: 122, day_zero: 1, day_space: 0, day_align: hmUI.align.LEFT, day_en_array: D, day_sc_array: D, day_tc_array: D, show_level: NORMAL }))
    safe('month', () => hmUI.createWidget(hmUI.widget.IMG_DATE, { month_startX: 277, month_startY: 122, month_zero: 1, month_space: 0, month_align: hmUI.align.LEFT, month_en_array: D, month_sc_array: D, month_tc_array: D, show_level: NORMAL }))
    txt('kcal', { x: 120, y: 62, w: 70, h: 30, type: hmUI.data_type.CAL })
    txt('temp', { x: 222, y: 62, w: 70, h: 30, type: hmUI.data_type.WEATHER_CURRENT, negative_image: 'd_minus.png', unit_en: 'd_deg.png', unit_sc: 'd_deg.png', unit_tc: 'd_deg.png', invalid_image: 'd_minus.png' })
    txt('stress', { x: 326, y: 62, w: 60, h: 30, type: hmUI.data_type.STRESS })
    txt('hum', { x: 222, y: 96, w: 70, h: 30, type: hmUI.data_type.HUMIDITY, unit_en: 'd_pct.png', unit_sc: 'd_pct.png', unit_tc: 'd_pct.png' })
    txt('steps', { x: 124, y: 346, w: 100, h: 30, type: hmUI.data_type.STEP })
    txt('hr', { x: 288, y: 348, w: 70, h: 30, type: hmUI.data_type.HEART, invalid_image: 'd_minus.png' })
    txt('dist', { x: 146, y: 384, w: 90, h: 30, type: hmUI.data_type.DISTANCE, dot_image: 'd_dot.png', unit_en: 'd_km.png', unit_sc: 'd_km.png', unit_tc: 'd_km.png' })
    txt('bat', { x: 214, y: 416, w: 70, h: 30, type: hmUI.data_type.BATTERY, unit_en: 'd_pct.png', unit_sc: 'd_pct.png', unit_tc: 'd_pct.png' })
    courier = safe('courier', () => hmUI.createWidget(hmUI.widget.IMG, { x: 145, y: 262, src: 'cour_0.png', show_level: NORMAL }))
    // AOD: czarne tlo + sama godzina
    safe('aodbg', () => hmUI.createWidget(hmUI.widget.FILL_RECT, { x: 0, y: 0, w: 480, h: 480, color: 0x000000, show_level: AOD }))
    safe('aodtime', () => hmUI.createWidget(hmUI.widget.IMG_TIME, {
      hour_zero: 1, hour_startX: 79, hour_startY: 190, hour_array: BIG, hour_space: 0, hour_align: hmUI.align.LEFT,
      minute_zero: 1, minute_startX: 233, minute_startY: 190, minute_array: BIG, minute_space: 0, minute_align: hmUI.align.LEFT,
      show_level: AOD }))
    safe('aodcolon', () => hmUI.createWidget(hmUI.widget.IMG, { x: 211, y: 190, src: 'colon.png', show_level: AOD }))
    this.startAnim()
  },
  startAnim() {
    if (!courier || tm) return
    const tick = () => { frame = (frame + 1) % 4; safe('anim', () => courier.setProperty(hmUI.prop.SRC, 'cour_' + frame + '.png')) }
    tm = (typeof timer !== 'undefined') ? timer.createTimer(0, 140, tick, {}) : setInterval(tick, 140)
  },
  stopAnim() {
    if (!tm) return
    if (typeof timer !== 'undefined') timer.stopTimer(tm); else clearInterval(tm)
    tm = null
  },
  onInit() {},
  onShow() { this.startAnim() },
  onHide() { this.stopAnim() },
  onDestroy() { this.stopAnim() }
})
