# Gateway iOS SDK

### Version: 2.0.

## Contents

```
Installation
Initialize the SDK
Session Overview
Creating a Session
Collecting Card Information
Manual Card Entry
Tokenization
Apple Pay
Configuration
Displaying the Apple Pay Button
Constructing and Using a PKPaymentRequest
Updating a Session with a PKPaymentToken
Completing an Apple Pay Transaction
Payer Authentication
3 D Secure
Authentication Details
Performing Authentication
Interpreting the Response
Additional Information
Device and Simulator Builds
```

# Compatibility

The Gateway SDK requires a minimum of iOS 11 + and is compatible with Swift 5 projects.

# Installation

To add the Gateway SDK into your Xcode Project, you can drag the Gateway.xcframework folder into
your Xcode project and add the library to your target's "Frameworks, Libraries and Embedded Content".

You can then import Gateway the framework where needed.

```
// AppDelegate.swift
import Gateway
```
You can also set the Gateway.xcframework up as a local swift package with the .binaryTarget
option.

The SDK depends on the uSDK.xcframework bundled in the zip file. Make sure this is also included in
your project as above.


# Initialize the SDK

Before it can be used, the iOS SDK must be initialized. It's recommended this operation be performed in
your AppDelegate class.

```
// AppDelegate.swift
GatewaySDK.shared.initialize(
merchantId: "YOUR_MERCHANT_ID",
merchantName: "Your Merchant Name",
merchantUrl: "https://your-merchant-url.com",
region: GatewayRegion.mtf
)
```

## Sessions

### Session Overview

The Gateway SDK flow is based around the concept of a _session_. A session is a temporary container for
any request fields and values of operations that reference a session. See Payment Session
documentation for more information.

Key Benefits

```
. Reduces PCI compliance costs as you do not handle or store any payment details.
. Facilitates ease of integration as you do not need to directly handle the values for the request
fields stored in a session.
. Reduces internal fraud as your staff has limited access to payer's details.
. Allows you to update the request fields and values stored against a session. This is useful when a
credit card expires or other details of a payer change.
. Allows you to retrieve the request fields and values contained in a session by specifying the
session identifier.
```

### Creating a Session

To initiate the payment flow on a mobile device, you need to create a session with the Gateway. Two API
calls need to be made to prepare this session for mobile transactions. These calls are secured by an API
password and thus need to be called from your private server.

```
. Create Session
```
```
Request Parameter Example
authenticationLimit 25
```
```
. Update Session
```
```
Request Parameter Existance Example
order.id Required your-order-id
order.amount Required 1.
order.currency Required AUD
authentication.acceptVersions Required 3DS
authentication.channel Required PAYER_APP
authentication.purpose Required PAYMENT_TRANSACTION
```
Note: The above api fields need to be loaded into the session before the call is made in the SDK to
authenticate the payer. How and when they are loaded into the session can be determined by your API
design.

Once a session is created on your server, you should return the session information back for use in
further operations.

```
let sessionId = "your-session-id"
let apiVersion = "61" // api version used to create the session.
let orderId = "your-order-id" // must match order id used on your server
let amount = "1.23"
let currency = "USD"
```
Note: the apiVersion needs to be the same for the whole transaction lifecycle. From Session creation
to final payment.


# Collecting Card Information

The SDK method to updateSession is optional to use but is recommended to help with merchant
server PCI scope. However the card and token information can be loaded via a different API design.
Please keep in mind they need to be present in the session before the call is made in the SDK to
authenticate the payer.

## Manual Card Entry

Using an existing Session, you may pass card information directly to the Gateway:

```
// The GatewayMap object provides support for building a nested map
structure using key-based dot(.) notation.
// Each parameter is similarly defined in your online integration guide.
var request = GatewayMap()
request.sourceOfFunds.provided.card.nameOnCard.value = nameOnCard
request.sourceOfFunds.provided.card.number.value = cardNumber
request.sourceOfFunds.provided.card.securityCode.value = cvv
request.sourceOfFunds.provided.card.expiry.month.value = expiryMM
request.sourceOfFunds.provided.card.expiry.year.value = expiryYY
```
```
GatewayAPI.shared.updateSession(sessionId, apiVersion: apiVersion,
payload: request) { (response) in
// handle result
}
```

## Tokenization

The SDK provides support to update a Session with card information, and you can use that Session to
perform several operations with the Gateway. Tokenization provides a way to retain a card on file, and
can be performed on your server with a valid Session. To use the mobile SDK to facilitate creating a card
token, follow these steps:

```
. Create and Update a Session using the SDK.
. Update the session with the customers card details via the Gateway SDK. GatewayAPI
updateSession method.
. Return the Session Id to your server and call the Create or Update Token method on the Gateway
with your private API credentials.
. A token id is returned and can be retained on your servers as a card-on-file.
```
See Create or Update Token documentation


## Apple Pay

As an alternative to collecting payment card details using fields, your app may also use Apple Pay to
collect card details.

### Configuration

To accept payments with Apple Pay, you must first configure your app for Apple Pay.
For more information see Configuring Your Environment in Apple's developer documentation.

```
When creating an Apple Pay Payment Processing Certificate be sure to use the certificate signing
request (CSR) provided to you by the Gateway.
```
### Displaying the Apple Pay Button

Apple provides the PKPaymentButton that you may use on your app's payment screens.

To determine if the device supports Apple Pay, use the canMakePayments method on
PKPaymentAuthorizationController.

### Constructing and Using a PKPaymentRequest

For comprehensive information on how to construct and use a PKPaymentRequest see Creating
Payment Requests in Apple's developer documentation.


### Updating a Session with a PKPaymentToken

After the user has authorized Apple Pay, your app needs to update the Gateway session with that
payment token.

To send the payment token to the gateway, you must first get the payment token as a String.

```
let tokenString = String(data: payment.token.paymentData, encoding.utf8)
```
Now, you can populate that token string into the GatewayMap as the devicePayment and specify that
the token came from Apple Pay by setting the walletProvider.

```
var request = GatewayMap()
request.sourceOfFunds.provided.card.devicePayment.paymentToken =
tokenString
request.order.walletProvider = "APPLE_PAY"
```
The GatewayMap for your request can now be sent to the Gateway using the updateSession method
on the GatewayAPI object.

```
GatewayAPI.shared.updateSession("<#session id#>", apiVersion: "<#Gateway
API Version#>", payload: request) { (result) in
switch result {
case .success(let response):
print(response.description)
case .error(let error):
print(error)
}
}
```
### Completing an Apple Pay Transaction

Once a session has been updated with the payment token from Apple Pay, the payment can be
completed from your merchant service just as any other payment is completed. However, the
order.walletProvider field must be set to "APPLE_PAY" when completing a payment on a session
that is using Apple Pay.


# Payer Authentication

### 3 D Secure

3-D Secure or 3 DS authentication is designed to protect online purchases against credit card fraud by
allowing you to authenticate the payer before submitting an Authorization or Pay transaction.

EMV 3 DS, also known as 3 DS 2 in the gateway, is the new version designed to enhance security in online
purchases while providing frictionless checkouts to payers who are considered low risk by the Access
Control Server (ACS). The ACS may determine the risk using information provided by the merchant,
device fingerprinting, and/or previous interactions with the payer. The ACS subjects the payer to a
challenge (for example, entering a PIN) only where additional verification is required to authenticate the
payer thereby providing increased conversion rates. Supported authentication schemes include
Mastercard Identity Check, Visa Secure, and American Express SafeKey.

Authentication within the mobile SDKs is limited to 3 DS 2 only. If 3 DS 2 is not available, the authentication
will not proceed. However, you can still proceed with the payment if the gateway recommends you to do
so.

For more detailed documentation plese see 3-D Secure Authentication


### Authentication Details

When you perform EMV 3 DS authentication (i.e. verify the identity of a cardholder) in a mobile app, the
embedded 3 DS SDK collects device metrics to send to the Gateway along with your transaction
information.

To increase the likelihood of the authentication being successful, provide as much information about the
payer and the transaction as possible. This additional information can be added to your session with
an Update Session request.

```
Parameter Existance Description
order.merchantCategoryCode Optional Same as the code in your merchant profile
billing.address parameter
group Optional
```
```
It is strongly recommended you include this in
your request whenever possible
shipping.address parameter
group Optional
```
```
It is strongly recommended you include this in
your request whenever possible
```
```
customer parameter group Optional It^ is^ strongly^ recommended^ you^ include^ this^ in
your request whenever possible
```
* The device parameter group as seen in the documentation is only relevent for browser based
payments. It should _NOT_ be used for mobile based payer authentications.

These metrics help the system determine how/if to authenticate the cardholder. During authentication,
the user can expect to experience one of two auth flows:

```
. Frictionless: The ACS has collected enough information about the cardholder to authenticate
them. No other action is needed by the user.
. Challenge: The ACS requires the cardholder complete an additional authentication step (enter a
one-time-password, login to their issuing bank, etc.) The embedded 3 DS SDK handles displaying
a native device interface for this challenge. The UI for these screens can be customized by
passing UICustomization params into the Gateway SDK during initialization.
```
For more detailed documentation plese see Authenticate Payer

Note: The parameter group for authentication.PSD2.exemption is currently not supported in the
SDK


## Performing Authentication

Payer authentication is considered its own transaction in the Gateway, and therefore needs a unique
transaction ID. If you are collecting payment for an order, you can correlate a payment and an
authentication transaction by using the same order ID for each, but each will be displayed as separate
transactions in the Gateway's web portal. Such as a UUID.

```
let request = AuthenticationRequest(navController: navController,
apiVersion: apiVersion,
sessionId: sessionId,
orderId: orderId,
transactionId: authenticationTxnId)
```
```
AuthenticationHandler.shared.authenticate(request) { (response) in
// handle response
}
```
Note: the authenticationTxnId is a unique identifier for this transaction to distinguish it from any
other transaction on the order. This is needed as the gateway will use the authenticationTxnId to
look up the authentication results that it stored when you asked the SDK to authenticate the payer. The
gateway will then pass the required information to the acquirer for the pay request.

## Interpreting the Response

The authenticate method will return an AuthenticationResponse object containing important
information about the outcome, as well as what actions were performed during the operation.

The most important field to consume is response.recommendation. It may contain the value
proceed or doNotProceed. You may interpret proceed as "OK to continue with a payment or
authorization". A value of doNotProceed would indicate that something failed during the authentication
operation. The AuthenticationError object can be used to determine more.

From Gateway API version 70+ you can get an error of

```
AuthenticationError.recommendation_ResubmitWithAlternativePaymentDetails
which indicates that you should ask the payer for alternative payment details (e.g. a new card or
another payment method) and resubmit the request with the new details.
AuthenticationError.recommendation_AbandonOrder indicates the payment service
provider, scheme or issuer require you to abandon the order.
AuthenticationError.recommendation_DoNotProceed indicates the gateway fails the
request, but there is no apparent way for this transaction to succeed.
```
See the integration guides for more information.


```
AuthenticationHandler.shared.authenticate(request) { (response) in
DispatchQueue.main.async {
switch response.recommendation {
case .doNotProceed:
if let error = response.error {
print("SDK Error: \
(error.localizedDescription)")
if let authError = error as?
AuthenticationError,
authError ==
.recommendation_ResubmitWithAlternativePaymentDetails {
// "Authentication not successful, re-enter
card details
}
}
// "Authentication not successful"
case .proceed:
// Proceed to submit the payment, authorization etc
}
}
}
```
If the authentication failed you can examine the response.error for more information about the
cause.


# Additional Information

## Device and Simulator Builds

The Gateway SDK is released with 2 builds, a “device” version and a “simulator” version.

Bitcode can only be enabled for binaries that DO NOT support x86_64. Customers are likely to prefer
the device version of SDK at release time, so they can enable bitcode in their apps which allows the app
to have a smaller footprint on a userʼs device.

However, while developing, many developers prefer to use a simulator, so the x86_64 architecture is
necessary. Additionally, during development, the app footprint is typically not a big concern. Gateway
releases both bitcode-enabled (“Device”) and bitcode-disabled (“Simulator”) versions of the SDK to
allow our customers to choose which they want to work with in any given scenario.

It is important to emphasize that the functionality and interface is exactly the same

See The Apple documentation for more.

```
App thinning overview
Basic optomization
```

