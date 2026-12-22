import Toybox.Application;
import Toybox.WatchUi;
import Toybox.Graphics;
import Toybox.System;
import Toybox.Timer;
import Toybox.ActivityMonitor;
import Toybox.Time;
import Toybox.Time.Gregorian;

class BeniApp extends Application.AppBase {
    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() {
        return [new BeniView()];
    }
}

class BeniView extends WatchUi.WatchFace {
    private var _timer = null;
    private var _frame = 0;
    private var _mode = 0;
    private var _turn = 0;
    private var _group = -1;
    private var _cycles as Toybox.Lang.Array<Toybox.Lang.Array<Toybox.Lang.Number>> = [
        [3,0,4,5,6,1,2,7,8],
        [7,0,3,1,2,4,5,6,8],
        [8,1,2,0,3,5,4,6,7],
        [9]
    ];
    private var _started = 0;
    private var _images as BeniImages;
    private var _lastMinute = -1;
    private var _hr = -1;
    private var _steps = 0;
    private var _battery = 0;

    function initialize() {
        WatchFace.initialize();
        _images = new BeniImages();
    }

    private function sampleData() {
        var steps = ActivityMonitor.getInfo().steps;
        _steps = steps == null ? 0 : steps;
        _battery = System.getSystemStats().battery.toNumber();
        var latest = ActivityMonitor.getHeartRateHistory(1, true).next();
        _hr = -1;
        if (latest != null && latest.heartRate != null &&
            latest.heartRate != ActivityMonitor.INVALID_HR_SAMPLE && latest.heartRate > 0) {
            _hr = latest.heartRate;
        }
    }

    private function stopMotion() {
        if (_timer != null) {
            _timer.stop();
            _timer = null;
        }
        _frame = 0;
    }

    function onExitSleep() {
        stopMotion();
        sampleData();
        var hour = System.getClockTime().hour;
        var group = 0;
        if (hour < 6 || hour >= 22 || _battery <= 20) {
            group = 3;
        } else if (_steps >= 10000) {
            group = 2;
        } else if (_steps >= 5000) {
            group = 1;
        } else {
            group = 0;
        }
        if (group != _group) {
            _group = group;
            _turn = 0;
        }
        _mode = _cycles[group][_turn];
        _turn = (_turn + 1) % _cycles[group].size();
        _started = System.getTimer();
        _timer = new Timer.Timer();
        _timer.start(method(:tick), 100, true);
        WatchUi.requestUpdate();
    }

    function tick() as Void {
        if (_timer == null) { return; }
        var ms = System.getTimer() - _started;
        if (ms >= 3000 || ms < 0) {
            stopMotion();
        } else {
            _frame = (ms / 100).toNumber();
        }
        WatchUi.requestUpdate();
    }

    function onEnterSleep() {
        stopMotion();
        _lastMinute = -1;
        WatchUi.requestUpdate();
    }

    function onHide() {
        stopMotion();
        _lastMinute = -1;
    }

    private function bitmap(dc, x, y, id) {
        dc.drawBitmap(x, y, WatchUi.loadResource(id));
    }

    private function two(dc, x, y, n, glyphs as Toybox.Lang.Array, spacing) {
        bitmap(dc, x, y, glyphs[(n / 10).toNumber()]);
        bitmap(dc, x + spacing, y, glyphs[n % 10]);
    }

    private function metric(dc, x, n) {
        if (n < 0) {
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
            dc.fillRectangle(x, 217, 7, 2);
            dc.fillRectangle(x+10, 217, 7, 2);
            return;
        }
        var divisor = 1;
        while (n >= divisor * 10) { divisor *= 10; }
        while (divisor > 0) {
            bitmap(dc, x, 208, _images.metric[(n / divisor).toNumber() % 10]);
            x += 11;
            divisor = (divisor / 10).toNumber();
        }
    }

    private function drawPose(dc, pose) {
        var xy = _images.offsets[_mode][_frame];
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.fillRectangle(45, 87, 170, 118);
        bitmap(dc, 45 + (xy >> 8), 87 + (xy & 255), pose);
    }

    function onUpdate(dc) {
        var now = System.getClockTime();
        if (_lastMinute != now.min) {
            sampleData();
            _lastMinute = now.min;
        }
        // Only load the current pose. The full animation never lives in RAM.
        var pose = _images.motion[_mode][_frame];
        if (_frame > 0 && _lastMinute == now.min && _images.drawnMinute == now.min) {
            drawPose(dc, pose);
            return;
        }
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        var date = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        bitmap(dc, 82, 14, _images.days[date.day_of_week-1]);
        two(dc, 109, 14, date.month, _images.small, 8);
        bitmap(dc, 125, 14, Rez.Drawables.Slash);
        two(dc, 130, 14, date.day, _images.small, 8);
        bitmap(dc, 151, 16, Rez.Drawables.Battery);
        dc.setColor(_battery <= 20 ? 0xff5555 : Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.fillRectangle(154, 19, ((_battery*15+50)/100).toNumber(), 5);
        two(dc, 52, 36, now.hour, _images.big, 37);
        two(dc, 138, 36, now.min, _images.big, 37);
        dc.setColor(0xff5555, Graphics.COLOR_BLACK);
        dc.fillRectangle(126, 47, 8, 8);
        dc.fillRectangle(126, 64, 8, 8);
        bitmap(dc, 0, 64, Rez.Drawables.Left);
        bitmap(dc, 219, 64, Rez.Drawables.Right);
        drawPose(dc, pose);
        bitmap(dc, 59, 207, Rez.Drawables.Heart);
        metric(dc, 82, _hr);
        var shift = _steps >= 100000 ? 10 : 0;
        bitmap(dc, 118-shift, 207, Rez.Drawables.Shoe);
        metric(dc, 139-shift, _steps);
        dc.setColor(0x555555, Graphics.COLOR_BLACK);
        dc.fillRectangle(100, 236, 60, 4);
        dc.setColor(0xff5555, Graphics.COLOR_BLACK);
        dc.fillRectangle(100, 236, _steps >= 10000 ? 60 : ((_steps*60+5000)/10000).toNumber(), 4);
        _images.drawnMinute = now.min;
    }
}
