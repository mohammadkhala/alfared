@extends('layouts.app')
@section('title', 'تسجيل الدخول — أبناء الفريد')

@section('content')
<div style="min-height:calc(100vh - 320px);display:flex;align-items:center;justify-content:center;padding:48px 20px;background:#F9FAFB;">
  <div style="background:#fff;border-radius:24px;padding:48px;width:100%;max-width:440px;box-shadow:0 8px 40px rgba(27,59,140,.12);">

    <div style="text-align:center;margin-bottom:32px;">
      <div style="width:64px;height:64px;background:linear-gradient(135deg,#1B3B8C,#2d4fb8);border-radius:16px;display:flex;align-items:center;justify-content:center;margin:0 auto 16px;">
        <svg viewBox="0 0 24 24" fill="none" stroke="white" width="28" height="28"><path d="M20 21v-2a4 4 0 00-4-4H8a4 4 0 00-4 4v2"/><circle cx="12" cy="7" r="4"/></svg>
      </div>
      <h1 style="font-size:1.6rem;font-weight:700;color:#1B3B8C;margin:0 0 6px;">تسجيل الدخول</h1>
      <p style="color:#6B7280;margin:0;font-size:14px;">أهلاً بك في شركة أبناء الفريد</p>
    </div>

    @if($errors->any())
      <div style="background:#FEF2F2;border:1px solid #FECACA;border-radius:10px;padding:12px 16px;margin-bottom:20px;color:#DC2626;font-size:14px;">
        {{ $errors->first() }}
      </div>
    @endif

    @if(session('success'))
      <div style="background:#F0FDF4;border:1px solid #BBF7D0;border-radius:10px;padding:12px 16px;margin-bottom:20px;color:#166534;font-size:14px;">
        {{ session('success') }}
      </div>
    @endif

    <form action="{{ route('login.submit') }}" method="POST">
      @csrf

      @php $emailMode = old('login_method') === 'email'; @endphp
      <input type="hidden" name="login_method" id="loginMethod" value="{{ $emailMode ? 'email' : 'phone' }}"/>

      {{-- Phone and e-mail both unlock the same account; the phone field is a
           composite widget so the two cannot share one input. --}}
      <div role="tablist" aria-label="طريقة تسجيل الدخول"
           style="display:flex;gap:6px;background:#F3F4F6;border-radius:12px;padding:4px;margin-bottom:16px;">
        <button type="button" role="tab" id="tabPhone" aria-controls="panePhone"
          aria-selected="{{ $emailMode ? 'false' : 'true' }}" tabindex="{{ $emailMode ? '-1' : '0' }}"
          onclick="setLoginMethod('phone')"
          style="flex:1;min-height:44px;border:none;border-radius:9px;cursor:pointer;font-family:inherit;font-size:14px;font-weight:700;transition:background .15s,color .15s;">
          رقم الهاتف
        </button>
        <button type="button" role="tab" id="tabEmail" aria-controls="paneEmail"
          aria-selected="{{ $emailMode ? 'true' : 'false' }}" tabindex="{{ $emailMode ? '0' : '-1' }}"
          onclick="setLoginMethod('email')"
          style="flex:1;min-height:44px;border:none;border-radius:9px;cursor:pointer;font-family:inherit;font-size:14px;font-weight:700;transition:background .15s,color .15s;">
          البريد الإلكتروني
        </button>
      </div>

      <div id="panePhone" role="tabpanel" aria-labelledby="tabPhone" style="margin-bottom:16px;{{ $emailMode ? 'display:none;' : '' }}">
        <x-phone-input name="phone" :value="old('phone')" :required="true"/>
        @error('phone')<p style="color:#EF4444;font-size:12px;margin:4px 0 0;">{{ $message }}</p>@enderror
      </div>

      <div id="paneEmail" role="tabpanel" aria-labelledby="tabEmail" style="margin-bottom:16px;{{ $emailMode ? '' : 'display:none;' }}">
        <input type="email" name="email" id="loginEmail" dir="ltr" autocomplete="email"
          aria-label="البريد الإلكتروني"
          inputmode="email" placeholder="name@example.com" value="{{ old('email') }}"
          required
          style="width:100%;padding:13px 16px;border:1.5px solid #E5E7EB;border-radius:12px;font-family:inherit;font-size:15px;box-sizing:border-box;text-align:start;transition:border-color .2s;"
          onfocus="this.style.borderColor='#1B3B8C'" onblur="this.style.borderColor='#E5E7EB'"/>
        @error('email')<p style="color:#EF4444;font-size:12px;margin:4px 0 0;">{{ $message }}</p>@enderror
      </div>

      <div style="margin-bottom:24px;">
        <label style="display:block;font-size:14px;font-weight:600;color:#374151;margin-bottom:6px;">كلمة المرور</label>
        <div style="position:relative;">
          <input type="password" name="password" id="pwdField" required placeholder="••••••••"
            style="width:100%;padding:13px 48px 13px 16px;border:1.5px solid #E5E7EB;border-radius:12px;font-family:inherit;font-size:15px;box-sizing:border-box;transition:border-color .2s;"
            onfocus="this.style.borderColor='#1B3B8C'" onblur="this.style.borderColor='#E5E7EB'"/>
          <button type="button" onclick="togglePwd()" tabindex="-1"
            style="position:absolute;inset-inline-end:14px;top:50%;transform:translateY(-50%);background:none;border:none;cursor:pointer;color:#9CA3AF;font-size:18px;">👁</button>
        </div>
      </div>

      <div style="display:flex;align-items:center;justify-content:space-between;gap:12px;margin-bottom:24px;">
        <label style="display:flex;align-items:center;gap:8px;cursor:pointer;font-size:14px;color:#4B5563;">
          <input type="checkbox" name="remember" style="accent-color:#1B3B8C;width:16px;height:16px;"/> تذكرني
        </label>
        <a href="{{ route('password.request') }}" style="font-size:14px;color:#1B3B8C;font-weight:600;">نسيت كلمة المرور؟</a>
      </div>

      <button type="submit" class="btn btn-blue" style="width:100%;padding:15px;font-size:16px;font-weight:700;border-radius:12px;">
        تسجيل الدخول
      </button>
    </form>

    {{-- WhatsApp code login is hidden: the sender number is reserved for
         password recovery only. --}}

    <p style="text-align:center;margin-top:20px;font-size:14px;color:#6B7280;">
      ليس لديك حساب؟
      <a href="{{ route('register') }}" style="color:#1B3B8C;font-weight:700;text-decoration:none;">إنشاء حساب جديد</a>
    </p>
  </div>
</div>

@push('scripts')
<script>
function setLoginMethod(method, focus = true) {
  document.getElementById('loginMethod').value = method;

  const panes = { phone: document.getElementById('panePhone'), email: document.getElementById('paneEmail') };
  const tabs  = { phone: document.getElementById('tabPhone'),  email: document.getElementById('tabEmail')  };

  for (const key of ['phone', 'email']) {
    const on = key === method;
    panes[key].style.display = on ? '' : 'none';
    tabs[key].setAttribute('aria-selected', on ? 'true' : 'false');
    tabs[key].tabIndex = on ? 0 : -1;
    paintTab(tabs[key], on);

    // A `required` field inside a hidden pane blocks submit and cannot be
    // focused to show the browser's own message, so required follows the tab.
    panes[key].querySelectorAll('input, select').forEach(el => {
      if (el.type === 'hidden') return;
      if (on) { if (el.dataset.wasRequired === '1') el.required = true; }
      else    { el.dataset.wasRequired = el.required ? '1' : '0'; el.required = false; }
    });
  }

  if (focus) {
    const first = panes[method].querySelector('input:not([type=hidden]), select');
    if (first) first.focus();
  }
}

function paintTab(btn, on) {
  btn.style.background = on ? '#1B3B8C' : 'transparent';
  btn.style.color      = on ? '#fff'    : '#4B5563';
}

// Arrow keys move between the two tabs, as a tablist is expected to.
document.querySelectorAll('[role=tab]').forEach(tab => {
  tab.addEventListener('keydown', e => {
    if (e.key !== 'ArrowRight' && e.key !== 'ArrowLeft') return;
    e.preventDefault();
    setLoginMethod(document.getElementById('loginMethod').value === 'phone' ? 'email' : 'phone');
  });
});

// Paint the initial state, and park `required` on the pane that starts hidden.
setLoginMethod(document.getElementById('loginMethod').value, false);

function togglePwd() {
  const f = document.getElementById('pwdField');
  f.type = f.type === 'password' ? 'text' : 'password';
}
</script>
@endpush
@endsection
