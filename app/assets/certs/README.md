# AWS app identity

Place these PEM files here (all certificates/keys are gitignored):

- AmazonRootCA1.pem — Amazon Root CA 1 from Amazon Trust Services.
- app-certificate.pem.crt — certificate for the **app** IoT thing.
- app-private.pem.key — that app certificate's private key.

Do not reuse the ESP32 certificate. Download the key when creating the certificate.
Activate both certificates and attach the scoped policy in docs/aws-iot-policy.json.
Files are loaded into a validating Dart SecurityContext; invalid certificates are
never accepted. Rebuild the app after changing asset files. LOCAL needs none of them.

These assets are appropriate only for the classroom demo: a private key bundled
in an APK can be extracted. Do not distribute this build as a public product.
