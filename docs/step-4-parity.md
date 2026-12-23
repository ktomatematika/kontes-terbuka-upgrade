<!-- KTOM REVIEW 5.6.2 | Record early feature coverage -->
# Step 4 account parity

Source `fcf48b95`, upgrade base `41c2486`. Ruby 3.4.13, Rails 8.1.4.1, bcrypt 3.1.22 and Rolify 6.0.1. No migrations, new columns or data import.

## Port and adaptations

- User and UserPasswordVerification keep hashed_password, salt, auth_token, verification, tries, lowercase usernames, exact email lookup and id-username URLs. Existing hashes are checked directly. New passwords require matching confirmation, six characters minimum and at most 72 bytes. Existing nullable province and status are allowed unless changed.
- Preserve the original OSN veteran checkbox, global roles, lookup models, province timezone, theme and referrer prompt. Registration ignores privileged fields. Activation creates the seven seeded notification preferences under a row lock.
- Pending activation expires after eight hours. Recovery uses a signed one-hour link bound to the latest stored token. The tenth failure starts recovery. A successful reset clears tries. A new recovery request invalidates the previous link. Activation and recovery cannot consume each other's links.
- Login, logout, password changes and recovery rotate the single auth_token, invalidating other devices including remembered logins. A change keeps this browser signed in. Reset requires a fresh login. Redirects accept local paths. Cookie settings include HttpOnly, SameSite Lax and Secure over HTTPS.
- Preserve the Indonesian sign, policy, help, session and password views, Haml forms, original validation plugin and styles. Use jQuery 3 ready callbacks and CSRF headers. Registration uses a development/test placeholder for CAPTCHA. Account routes stay disabled in production. Root redirects to sign or the owner's profile.
- Step 5 owns the directory, search, enabled-user profile visibility from Ability, staff access, role changes, impersonation, admin credential edits and deletion. Contest history, points, refresh callbacks, uploads and notification settings await their modules. Step 11 needs real delivery, CAPTCHA and scheduled pending-account cleanup.

## Private browser test

Use the SSH tunnel and http://127.0.0.1:3000/users/sign with synthetic data only. Choose Bali and check WITA. Try signing in before verification. Retrieve the latest message in SSH after registration and again after requesting a reset.

```bash
cd ~/codex-ws/kontes-terbuka-upgrade
export PATH="$HOME/.local/share/ktom-upgrade/ruby/bin:$PATH"
bin/account-message peserta01@example.invalid
```

Substitute the exact test address. Keep links private. Development stores files under tmp/account-outbox with mode 0600. Tests capture messages in memory. No external messages are sent. After fixing a local delivery failure, request recovery again or resend a pending verification with the following command.

```bash
bin/rails runner 'User.find_by!(email: "peserta01@example.invalid", enabled: false).send_verify_email'
```

After eight hours the link is invalid. To release a synthetic registration for retry, check its identity and call destroy_if_unverified on that single pending record. The method rechecks expiry and enabled state under lock.

Verify once, retry the link, log in by username, edit the profile, log out and use email with Ingat saya. Change the password and test recovery in a fresh session. Reject reused links and access to a second account. Check the console, network requests and journal for unexpected external requests or secret values.

## Verification

Run bin/verify on the isolated check prefix. UserTest covers legacy hashes, validation, defaults, roles and expiry. AccountsTest covers registration through login, duplicate checks, lockout, recovery, owner permissions, session changes, CSRF and path filtering. Keep the full regression suite and HTTP checks for /up, /maintenance and /users/sign. The host run and interactive browser checks are required before sign-off.
