#!/usr/bin/env python3
"""Hey Siri listener: hears the pair 'Hey Siri' through the microphone and signals the app to open Siri."""
import argparse, json, os, signal, sys, time, wave

HEY = os.environ.get('HEYSIRI_DIR') or os.path.expanduser('~/heysiri')
MODEL = os.path.join(HEY, 'vosk-model-small-en-us-0.15')
LOG = os.path.join(HEY, 'hey_siri.log')
RATE = 16000
BLOCK = 4000  # 0.25 s
GRAMMAR = json.dumps(['hey siri', 'hey', 'siri', '[unk]'])


def log(msg):
    try:
        with open(LOG, 'a') as f:
            f.write(time.strftime('%Y-%m-%d %H:%M:%S ') + msg + '\n')
    except Exception:
        pass


def is_wake(text):
    """True only when the words 'hey' and 'siri' occur next to each other, in that order."""
    words = text.split()
    for i in range(len(words) - 1):
        if words[i] == 'hey' and words[i + 1] == 'siri':
            return True
    return False


def run_file(path, model):
    import vosk
    rec = vosk.KaldiRecognizer(model, RATE, GRAMMAR)
    wf = wave.open(path, 'rb')
    if wf.getnchannels() != 1 or wf.getsampwidth() != 2 or wf.getframerate() != RATE:
        sys.stderr.write('wav must be 16 kHz mono 16-bit\n'); sys.exit(2)
    last = ''
    while True:
        data = wf.readframes(BLOCK)
        if not data:
            break
        if rec.AcceptWaveform(data):
            txt = json.loads(rec.Result()).get('text', '')
        else:
            txt = json.loads(rec.PartialResult()).get('partial', '')
        if txt and txt != last:
            last = txt
            print('heard:', txt, '-> wake' if is_wake(txt) else '')
    txt = json.loads(rec.FinalResult()).get('text', '')
    print('final:', txt, '-> wake' if is_wake(txt) else '')


def run_live(parent_pid, model):
    import sounddevice as sd
    import vosk
    rec = vosk.KaldiRecognizer(model, RATE, GRAMMAR)
    cooldown_until = 0.0
    last_logged = ''
    last_change = time.time()
    log('listening started (pid %d, parent %s)' % (os.getpid(), parent_pid))
    with sd.RawInputStream(samplerate=RATE, blocksize=BLOCK, dtype='int16', channels=1) as stream:
        while True:
            data, overflowed = stream.read(BLOCK)
            if overflowed:
                log('input overflow')
            if rec.AcceptWaveform(bytes(data)):
                txt = json.loads(rec.Result()).get('text', '')
                kind = 'final'
            else:
                txt = json.loads(rec.PartialResult()).get('partial', '')
                kind = 'heard'
            now = time.time()
            if txt != last_logged:
                last_logged = txt
                last_change = now
                if txt:
                    log('%s: %s' % (kind, txt))
            if is_wake(txt) and now >= cooldown_until:
                cooldown_until = now + 8.0
                log('WAKE WORD: ' + txt)
                if parent_pid:
                    try:
                        os.kill(parent_pid, signal.SIGUSR1)
                    except Exception as e:
                        log('signal failed: %s' % e)
                rec = vosk.KaldiRecognizer(model, RATE, GRAMMAR)
                last_logged = ''
                last_change = now
            elif txt and now - last_change > 2.0:
                # Silence: clear old partial words so "hey" cannot pair with a much later "siri".
                rec = vosk.KaldiRecognizer(model, RATE, GRAMMAR)
                log('reset after silence (dropped: %s)' % txt)
                last_logged = ''
                last_change = now


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--parent-pid', type=int, default=0)
    ap.add_argument('--wav', default='')
    args = ap.parse_args()
    import vosk
    model = vosk.Model(MODEL)
    if args.wav:
        run_file(args.wav, model)
    else:
        run_live(args.parent_pid, model)


if __name__ == '__main__':
    main()
