import '../../domain/ledger/ledger.dart';
import '../../domain/models.dart';
import '../db/database.dart';

LedgerEntry toLedger(TxnRow r, {String? merchantName}) => LedgerEntry(
  id: r.id,
  accountId: r.accountId,
  amountPaise: r.amountPaise,
  direction: enumByName(TxnDirection.values, r.direction, TxnDirection.debit),
  status: enumByName(TxnStatus.values, r.status, TxnStatus.cleared),
  source: enumByName(TxnSource.values, r.source, TxnSource.manual),
  occurredAt: r.occurredAt,
  isTransfer: r.isTransfer,
  isLinkedTransfer: r.transferGroupId != null,
  isRefund: r.isRefund,
  reference: r.reference,
  merchant: merchantName ?? r.merchantRaw,
  accountSuffix: r.accountSuffix,
  counterpartySuffix: r.counterpartySuffix,
  categoryId: r.categoryId,
  hasSmsSource: r.hasSmsSource,
  hasNotificationSource: r.hasNotificationSource,
  peerPaise: r.peerSharePaise + r.reimbursePaise,
);

extension TxnRowX on TxnRow {
  TxnDirection get dir => enumByName(TxnDirection.values, direction, TxnDirection.debit);
  TxnStatus get stat => enumByName(TxnStatus.values, status, TxnStatus.cleared);
  TxnSource get src => enumByName(TxnSource.values, source, TxnSource.manual);
  TxnChannel get chan => enumByName(TxnChannel.values, channel, TxnChannel.other);
  bool get isCredit => dir == TxnDirection.credit;
  int get signedPaise => isCredit ? amountPaise : -amountPaise;

  /// Your own share (excludes money lent / split / repaid to friends, and
  /// money you will get back or that paid you back: reimbursements).
  int get ownPaise => (amountPaise - peerSharePaise - reimbursePaise).clamp(0, amountPaise);
}
