#include "SecretStore.h"

#include <QHash>
#include <QMutex>
#include <QMutexLocker>
#include <QtGlobal>

#ifdef HAVE_LIBSECRET
#pragma push_macro("signals")
#undef signals
#include <libsecret/secret.h>
#pragma pop_macro("signals")
#endif

namespace Finly {

namespace {

bool g_disabledForTesting = false;
bool g_useInMemoryForTesting = false;
QMutex g_memMutex;
QHash<QString, QString> g_memStore;

bool isDisabled()
{
    return g_disabledForTesting || qEnvironmentVariableIsSet("FINLY_DISABLE_KEYRING");
}

#ifdef HAVE_LIBSECRET
const SecretSchema *finlySecretSchema()
{
    static const SecretSchema schema = {
        "com.kumar.finly.apikey",
        SECRET_SCHEMA_NONE,
        {
            {"service", SECRET_SCHEMA_ATTRIBUTE_STRING},
            {"key", SECRET_SCHEMA_ATTRIBUTE_STRING},
            {nullptr, static_cast<SecretSchemaAttributeType>(0)}
        },
        0, nullptr, nullptr, nullptr, nullptr, nullptr, nullptr, nullptr
    };
    return &schema;
}
#endif

} // namespace

void SecretStore::setDisabledForTesting(bool disabled)
{
    g_disabledForTesting = disabled;
}

void SecretStore::setInMemoryBackendForTesting(bool enabled)
{
    QMutexLocker locker(&g_memMutex);
    g_useInMemoryForTesting = enabled;
    if (!enabled) {
        g_memStore.clear();
    }
}

void SecretStore::clearInMemoryBackendForTesting()
{
    QMutexLocker locker(&g_memMutex);
    g_memStore.clear();
}

bool SecretStore::isSupported()
{
    if (g_useInMemoryForTesting) {
        return true;
    }
    if (isDisabled()) {
        return false;
    }
#ifdef HAVE_LIBSECRET
    return true;
#else
    return false;
#endif
}

bool SecretStore::storeSecret(const QString &keyName, const QString &secret)
{
    if (keyName.trimmed().isEmpty()) {
        return false;
    }
    if (g_useInMemoryForTesting) {
        QMutexLocker locker(&g_memMutex);
        if (secret.isEmpty()) {
            g_memStore.remove(keyName);
        } else {
            g_memStore.insert(keyName, secret);
        }
        return true;
    }
    if (isDisabled()) {
        return false;
    }
#ifdef HAVE_LIBSECRET
    if (secret.isEmpty()) {
        return deleteSecret(keyName);
    }
    GError *error = nullptr;
    const QByteArray keyUtf8 = keyName.toUtf8();
    const QByteArray labelUtf8 = QStringLiteral("Finly API Key (%1)").arg(keyName).toUtf8();
    const QByteArray secretUtf8 = secret.toUtf8();

    const gboolean ok = secret_password_store_sync(
        finlySecretSchema(),
        SECRET_COLLECTION_DEFAULT,
        labelUtf8.constData(),
        secretUtf8.constData(),
        nullptr,
        &error,
        "service", "finly",
        "key", keyUtf8.constData(),
        nullptr);
    if (error) {
        g_error_free(error);
        return false;
    }
    return ok == TRUE;
#else
    Q_UNUSED(secret)
    return false;
#endif
}

std::optional<QString> SecretStore::lookupSecret(const QString &keyName)
{
    if (keyName.trimmed().isEmpty()) {
        return std::nullopt;
    }
    if (g_useInMemoryForTesting) {
        QMutexLocker locker(&g_memMutex);
        auto it = g_memStore.constFind(keyName);
        if (it != g_memStore.constEnd()) {
            return it.value();
        }
        return std::nullopt;
    }
    if (isDisabled()) {
        return std::nullopt;
    }
#ifdef HAVE_LIBSECRET
    GError *error = nullptr;
    const QByteArray keyUtf8 = keyName.toUtf8();
    gchar *password = secret_password_lookup_sync(
        finlySecretSchema(),
        nullptr,
        &error,
        "service", "finly",
        "key", keyUtf8.constData(),
        nullptr);
    if (error) {
        g_error_free(error);
        return std::nullopt;
    }
    if (!password) {
        return std::nullopt;
    }
    const QString result = QString::fromUtf8(password);
    secret_password_free(password);
    return result;
#else
    return std::nullopt;
#endif
}

bool SecretStore::deleteSecret(const QString &keyName)
{
    if (keyName.trimmed().isEmpty()) {
        return false;
    }
    if (g_useInMemoryForTesting) {
        QMutexLocker locker(&g_memMutex);
        g_memStore.remove(keyName);
        return true;
    }
    if (isDisabled()) {
        return false;
    }
#ifdef HAVE_LIBSECRET
    GError *error = nullptr;
    const QByteArray keyUtf8 = keyName.toUtf8();
    secret_password_clear_sync(
        finlySecretSchema(),
        nullptr,
        &error,
        "service", "finly",
        "key", keyUtf8.constData(),
        nullptr);
    if (error) {
        g_error_free(error);
        return false;
    }
    return true;
#else
    return false;
#endif
}

} // namespace Finly
