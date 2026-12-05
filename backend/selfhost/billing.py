"""Play purchase verification. Off unless explicitly enabled on a reviewed test server."""
import hashlib
import os
from datetime import datetime, timezone
from urllib.parse import quote

PACKAGE = "com.moyassin1000.wordmaster"
SUBS = frozenset(("wordmaster_premium_monthly", "wordmaster_premium_yearly"))
LIFETIME = "wordmaster_remove_ads"
PRODUCTS = SUBS | {LIFETIME}
ENABLED = os.environ.get("WM_ENABLE_BILLING") == "1"

def account_hash(user_id):
    return hashlib.sha256(user_id.encode("utf-8")).hexdigest()

def parse_expiry(value):
    try:return datetime.fromisoformat(value.replace("Z","+00:00"))
    except (ValueError,TypeError,AttributeError):return None

def validate_purchase(product, response, user_id, now=None):
    now=now or datetime.now(timezone.utc)
    expected=account_hash(user_id)
    if product in SUBS:
        if response.get("externalAccountIdentifiers",{}).get("obfuscatedExternalAccountId")!=expected:return False
        if response.get("subscriptionState") not in (
            "SUBSCRIPTION_STATE_ACTIVE","SUBSCRIPTION_STATE_IN_GRACE_PERIOD","SUBSCRIPTION_STATE_CANCELED"):return False
        for item in response.get("lineItems",[]):
            expiry=parse_expiry(item.get("expiryTime"))
            if item.get("productId")==product and expiry and expiry.tzinfo is not None and expiry>now:return True
        return False
    if product==LIFETIME:
        return (response.get("obfuscatedExternalAccountId")==expected and
                response.get("purchaseState")==0 and response.get("consumptionState")==0)
    return False

def publisher_request(product, token):
    # Imported only on an explicitly enabled server. No Google API is called in CI.
    import google.auth
    from google.auth.transport.requests import AuthorizedSession
    credentials,_=google.auth.default(scopes=["https://www.googleapis.com/auth/androidpublisher"])
    base="https://androidpublisher.googleapis.com/androidpublisher/v3/applications/"+PACKAGE
    if product in SUBS:
        path="/purchases/subscriptionsv2/tokens/"+quote(token,safe="")
    elif product==LIFETIME:
        path="/purchases/products/"+quote(product,safe="")+"/tokens/"+quote(token,safe="")
    else:raise ValueError("Invalid product")
    with AuthorizedSession(credentials) as session:
        r=session.get(base+path,timeout=20)
        if r.status_code in (404,410):return {}
        r.raise_for_status()
        return r.json()

def verify(product,token,user_id):
    if not ENABLED:raise RuntimeError("Billing disabled")
    if product not in PRODUCTS or not isinstance(token,str) or not 1<=len(token)<=3000:raise ValueError("Invalid purchase")
    return validate_purchase(product,publisher_request(product,token),user_id)
