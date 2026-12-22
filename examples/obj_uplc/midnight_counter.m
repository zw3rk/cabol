@target(midnight-zkir-v1)
@ledger Bool enabled = false;
@argument Bool flag;
@validator(midnight) Counter
@implementation Counter
- (void)counter {
  require(flag);
  [self write:enabled value:flag];
  return;
}
@end
