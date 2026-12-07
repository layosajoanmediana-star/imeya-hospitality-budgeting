import './globals.css';
import type { Metadata } from 'next';
export const metadata: Metadata = { title:'IMEYA | Hospitality Budgeting', description:'Multi-SBU hospitality budgeting, forecasting and consolidation', icons:{icon:'/imeya-logo.webp'} };
export default function RootLayout({children}:{children:React.ReactNode}) { return <html lang="en"><body>{children}</body></html>; }
