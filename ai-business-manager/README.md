# PRAVEEN PHARMA AI — standalone app foundation

This is a separate, additive app folder. It does not alter the existing PRAVEEN PHARMA brochure, Admin or PRAVEEN PHARMA SHOP.

## Current stage
- Responsive owner dashboard
- Partner/customer list for hospitals, medical shops, clinics and distributors
- WhatsApp opt-in and do-not-contact controls
- WhatsApp message preparation preview (does not send)
- AI call plan preview (does not place calls)
- Follow-up reminders and activity history
- Prototype data stored in the current browser only

## Not live yet
WhatsApp sending, AI phone calls, cloud database, owner authentication, scheduled automation and live analytics are not connected. The interface does not pretend that a message or call has been sent.

## Production steps
1. Deploy as a separate Cloudflare Pages project with ai-business-manager as the project root.
2. Use a dedicated Supabase project or isolated schema with owner authentication, row-level security, partner records, consent evidence, follow-up jobs, call outcomes and audit logs.
3. Add server-side Edge Functions for WhatsApp Business Platform and voice-provider APIs. Provider secrets must stay server-side; never put service-role keys or API tokens in browser JavaScript.
4. Use official WhatsApp Business Platform messaging, approved templates where required, opt-in records and immediate opt-out handling.
5. Connect a voice AI/telephony provider with verified caller ID, AI disclosure, do-not-call controls, human handoff and lawful recording notices.
6. Test internally before enabling customer automation. All automatic campaigns remain OFF until owner approval.

Open index.html in a modern browser for the prototype. Data is local to that browser and is not synced between devices.
