import '../../domain/subscription.dart';

abstract interface class SubscriptionRepository {
  Future<AexvaSubscription> fetch(Uri subscriptionUri);
}
