import { APP_CONFIG } from './config';
import type { OrderRecord, PricingPlanRecord, UserRecord } from './types';

export interface GstInvoiceData {
  documentType: 'TAX_INVOICE' | 'PAYMENT_RECEIPT';
  invoiceNumber: string;
  issuedAt: string;
  supplier: {
    name: string;
    gstin: string | null;
    hsnSac: string;
    address: string;
  };
  buyer: {
    contact: string;
    name: string;
  };
  item: {
    description: string;
    planCode: string;
    grossInr: number;
    upgradeCreditInr: number;
    taxableValueInr: number;
    cgst9Inr: number;
    sgst9Inr: number;
    totalGstInr: number;
    netPayableInr: number;
  };
  currency: 'INR';
  razorpayOrderId: string;
  billingChannel: string;
}

export function buildGstInvoice(
  order: OrderRecord,
  plan: PricingPlanRecord,
  user: UserRecord,
): GstInvoiceData {
  const netPayableInr = round2(order.netPayablePaise / 100);
  const totalGstInr = round2(order.gstAmountPaise / 100);
  const taxableValueInr = round2(netPayableInr - totalGstInr);
  const halfGst = round2(totalGstInr / 2);

  const hasGstin =
    Boolean(APP_CONFIG.supplierGstin.trim()) &&
    !APP_CONFIG.supplierGstin.toUpperCase().includes('PENDING');

  return {
    documentType: hasGstin ? 'TAX_INVOICE' : 'PAYMENT_RECEIPT',
    invoiceNumber: order.invoiceNumber ?? `DRAFT-${order.id.slice(0, 8).toUpperCase()}`,
    issuedAt: order.updatedAt,
    supplier: {
      name: APP_CONFIG.supplierName,
      gstin: hasGstin ? APP_CONFIG.supplierGstin : null,
      hsnSac: APP_CONFIG.supplierHsnSac,
      address: APP_CONFIG.supplierAddress,
    },
    buyer: {
      contact: user.phone ?? user.email ?? 'Parent Account',
      name: user.displayName ?? 'Parent / Guardian',
    },
    item: {
      description: `${plan.name} (Digital Educational App Access)`,
      planCode: plan.code,
      grossInr: round2(order.grossAmountPaise / 100),
      upgradeCreditInr: round2(order.upgradeCreditPaise / 100),
      taxableValueInr,
      cgst9Inr: halfGst,
      sgst9Inr: round2(totalGstInr - halfGst),
      totalGstInr,
      netPayableInr,
    },
    currency: 'INR',
    razorpayOrderId: order.razorpayOrderId,
    billingChannel: order.billingChannel,
  };
}

export function renderGstInvoiceHtml(inv: GstInvoiceData): string {
  const esc = (s: string) =>
    s.replace(/[&<>"']/g, (ch) =>
      ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[ch] ?? ch),
    );
  const heading = inv.documentType === 'TAX_INVOICE' ? 'Tax Invoice' : 'Payment Receipt';
  return `<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8" />
<title>${heading} ${esc(inv.invoiceNumber)}</title>
<style>
  body{font-family:system-ui,sans-serif;max-width:720px;margin:24px auto;padding:20px;color:#222}
  h1{margin:0 0 4px;font-size:22px}
  .meta{color:#555;font-size:13px;margin-bottom:20px}
  table{width:100%;border-collapse:collapse;margin:16px 0}
  th,td{border:1px solid #ddd;padding:10px;text-align:left;font-size:14px}
  .r{text-align:right}
  .tot{font-weight:700;background:#fff8ec}
</style>
</head>
<body>
  <h1>${heading} — ${esc(inv.invoiceNumber)}</h1>
  <div class="meta">Issued: ${esc(inv.issuedAt)} | Razorpay Order: ${esc(inv.razorpayOrderId)}</div>
  <p><strong>Issued By:</strong> ${esc(inv.supplier.name)}<br />
     ${inv.supplier.gstin ? `GSTIN: ${esc(inv.supplier.gstin)} | SAC/HSN: ${esc(inv.supplier.hsnSac)}<br />` : '<em>GST registration pending — this is a payment receipt, not a GST tax invoice.</em><br />'}
     ${esc(inv.supplier.address)}</p>
  <p><strong>Bill To:</strong> ${esc(inv.buyer.name)} (${esc(inv.buyer.contact)})</p>
  <table>
    <thead><tr><th>Description</th><th class="r">Amount (INR)</th></tr></thead>
    <tbody>
      <tr><td>${esc(inv.item.description)}</td><td class="r">${inv.item.grossInr.toFixed(2)}</td></tr>
      ${inv.item.upgradeCreditInr > 0 ? `<tr><td>Upgrade Credit Applied</td><td class="r">-${inv.item.upgradeCreditInr.toFixed(2)}</td></tr>` : ''}
      ${inv.supplier.gstin ? `<tr><td>Taxable Value (Excl. GST)</td><td class="r">${inv.item.taxableValueInr.toFixed(2)}</td></tr>
      <tr><td>CGST (9%)</td><td class="r">${inv.item.cgst9Inr.toFixed(2)}</td></tr>
      <tr><td>SGST (9%)</td><td class="r">${inv.item.sgst9Inr.toFixed(2)}</td></tr>` : ''}
      <tr class="tot"><td>Total Paid</td><td class="r">₹${inv.item.netPayableInr.toFixed(2)}</td></tr>
    </tbody>
  </table>
  <p class="meta">Computer-generated ${heading.toLowerCase()}. ${inv.supplier.gstin ? 'Interstate orders apply IGST 18% instead of CGST/SGST split — confirm with your CA.' : 'GST breakdown activates automatically once SUPPLIER_GSTIN is configured.'}</p>
</body>
</html>`;
}

function round2(n: number): number {
  return Math.round(n * 100) / 100;
}
