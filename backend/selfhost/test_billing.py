import unittest
from datetime import datetime, timezone
import billing

class BillingTests(unittest.TestCase):
    def test_disabled(self):self.assertFalse(billing.ENABLED)
    def test_lifetime_requires_account_and_paid_unconsumed(self):
        value={"obfuscatedExternalAccountId":billing.account_hash("u1"),"purchaseState":0,"consumptionState":0}
        self.assertTrue(billing.validate_purchase(billing.LIFETIME,value,"u1"))
        self.assertFalse(billing.validate_purchase(billing.LIFETIME,value,"u2"))
        self.assertFalse(billing.validate_purchase(billing.LIFETIME,{**value,"purchaseState":1},"u1"))
        self.assertFalse(billing.validate_purchase(billing.LIFETIME,{**value,"consumptionState":1},"u1"))
    def test_subscription_requires_future_expiry_and_product(self):
        product="wordmaster_premium_monthly"
        now=datetime(2026,1,1,tzinfo=timezone.utc)
        value={"externalAccountIdentifiers":{"obfuscatedExternalAccountId":billing.account_hash("u1")},"subscriptionState":"SUBSCRIPTION_STATE_ACTIVE","lineItems":[{"productId":product,"expiryTime":"2027-01-01T00:00:00Z"}]}
        self.assertTrue(billing.validate_purchase(product,value,"u1",now))
        self.assertFalse(billing.validate_purchase("wordmaster_premium_yearly",value,"u1",now))
        self.assertFalse(billing.validate_purchase(product,{**value,"subscriptionState":"SUBSCRIPTION_STATE_ON_HOLD"},"u1",now))
        self.assertFalse(billing.validate_purchase(product,{**value,"lineItems":[{"productId":product,"expiryTime":"2025-01-01T00:00:00Z"}]},"u1",now))
