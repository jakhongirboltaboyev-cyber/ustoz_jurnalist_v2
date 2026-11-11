'use strict';

const start = document.getElementById('start');
const googleButton = document.getElementById('google-button');
const confirmation = document.getElementById('confirmation');
const selectedAccount = document.getElementById('selected-account');
const deleteButton = document.getElementById('delete');
const cancel = document.getElementById('cancel');
const statusText = document.getElementById('status');
let proof;
let credential;
let googleScript;

function loadGoogle() {
  googleScript ??= new Promise((resolve, reject) => {
    const script = document.createElement('script');
    script.src = 'https://accounts.google.com/gsi/client';
    script.onload = resolve;
    script.onerror = () => {
      googleScript = undefined;
      script.remove();
      reject(new Error('Google unavailable'));
    };
    document.head.append(script);
  });
  return googleScript;
}

function reset() {
  proof = undefined;
  credential = undefined;
  selectedAccount.textContent = '';
  googleButton.replaceChildren();
  confirmation.hidden = true;
  start.disabled = false;
}

function receiveCredential(response) {
  if (!proof || typeof response.credential !== 'string') return;
  credential = response.credential;
  googleButton.replaceChildren();
  selectedAccount.textContent = 'Google oynasida tanlagan hisobingizga bog‘langan Ustoz jurnalist akkaunti o‘chiriladi.';
  confirmation.hidden = false;
  statusText.textContent = '';
}

start.addEventListener('click', async () => {
  start.disabled = true;
  statusText.textContent = 'Google orqali tasdiqlash tayyorlanmoqda…';
  try {
    const response = await fetch('/v1/account-deletion/challenge', {
      method: 'POST', credentials: 'same-origin', cache: 'no-store',
    });
    if (!response.ok) throw new Error('Challenge unavailable');
    proof = await response.json();
    await loadGoogle();
    const currentProof = proof;
    google.accounts.id.initialize({
      client_id: currentProof.client_id, nonce: currentProof.nonce,
      callback: response => {
        if (proof === currentProof) receiveCredential(response);
      },
      auto_select: false, button_auto_select: false,
    });
    google.accounts.id.renderButton(googleButton, {theme: 'outline', size: 'large'});
    statusText.textContent = 'Ustoz jurnalist’da ishlatgan Google hisobini tanlang.';
  } catch {
    reset();
    statusText.textContent = 'Google orqali tasdiqlash hozir mavjud emas. Keyinroq qayta urinib ko‘ring.';
  }
});

cancel.addEventListener('click', () => {
  reset();
  statusText.textContent = 'O‘chirish bekor qilindi.';
});

deleteButton.addEventListener('click', async () => {
  if (!proof || !credential) return;
  deleteButton.disabled = cancel.disabled = true;
  statusText.textContent = 'Hisob o‘chirilmoqda…';
  try {
    const response = await fetch('/v1/account-deletion/confirm', {
      method: 'POST', credentials: 'same-origin', cache: 'no-store',
      headers: {'Content-Type': 'application/json'},
      body: JSON.stringify({challenge_id: proof.challenge_id, id_token: credential, confirm: true}),
    });
    reset();
    if (response.status === 204) {
      start.hidden = true;
      statusText.textContent = 'Ustoz jurnalist hisobi va serverdagi tegishli ma’lumotlar o‘chirildi.';
      if (response.headers.get('X-Apple-Revocation') === 'manual') {
        statusText.textContent += ' Apple ruxsatini Apple hisob sozlamalaridan ham bekor qiling.';
      }
    } else if (response.status === 404) {
      statusText.textContent = 'Bu Google hisobi Ustoz jurnalist akkauntiga bog‘lanmagan. Boshqa hisobni tanlashingiz mumkin.';
    } else {
      statusText.textContent = 'O‘chirish tasdiqlanmadi. Google orqali tasdiqlashni qaytadan boshlang.';
    }
  } catch {
    reset();
    statusText.textContent = 'Serverdan yakuniy javob olinmadi. Holatni tekshirish uchun qayta urinib ko‘ring.';
  } finally {
    deleteButton.disabled = cancel.disabled = false;
  }
});
