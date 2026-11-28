import { Component, OnInit, signal } from '@angular/core';
import { SystemStatus, SystemStatusService } from './system-status.service';

type ConnectionState =
  | { kind: 'loading' }
  | { kind: 'connected'; data: SystemStatus }
  | { kind: 'error' };

@Component({
  selector: 'app-root',
  templateUrl: './app.html',
  styleUrl: './app.scss'
})
export class App implements OnInit {
  protected readonly connection = signal<ConnectionState>({ kind: 'loading' });

  constructor(private readonly systemStatusService: SystemStatusService) {}

  ngOnInit(): void {
    this.loadStatus();
  }

  protected loadStatus(): void {
    this.connection.set({ kind: 'loading' });
    this.systemStatusService.getStatus().subscribe({
      next: (data) => this.connection.set({ kind: 'connected', data }),
      error: () => this.connection.set({ kind: 'error' })
    });
  }
}
