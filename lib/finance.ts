export type DriverInput = { capacity:number; days:number; occupancy:number; adr:number; seats:number; turns:number; averageCheck:number; laundryKg:number; laundryRate:number; commissaryUnits:number; unitPrice:number; banquetRevenue:number };
export function calculateDrivers(d: DriverInput) {
  const rooms = d.capacity*d.days*(d.occupancy/100)*d.adr;
  const food = d.seats*d.turns*d.days*d.averageCheck;
  const laundry = d.laundryKg*d.laundryRate;
  const commissary = d.commissaryUnits*d.unitPrice;
  return { rooms, food, laundry, commissary, banquet:d.banquetRevenue, total:rooms+food+laundry+commissary+d.banquetRevenue,
    availableRoomNights:d.capacity*d.days, occupiedRoomNights:d.capacity*d.days*(d.occupancy/100),
    revpar:d.adr*(d.occupancy/100), covers:d.seats*d.turns*d.days };
}
export function calculatePnl(a:{revenue:number;cos:number;directOpex:number;undistributed:number;fixedCharges:number;nonOperating:number;taxRate:number}) {
  const grossProfit=a.revenue-a.cos, gop=grossProfit-a.directOpex, ebitda=gop-a.undistributed, ebit=ebitda-a.fixedCharges, ebt=ebit-a.nonOperating;
  const tax=Math.max(0,ebt)*a.taxRate/100;
  return {grossProfit,gop,ebitda,ebit,ebt,tax,eat:ebt-tax,ebitdaMargin:a.revenue?ebitda/a.revenue*100:0};
}
