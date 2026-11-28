import { Injectable, inject } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { Observable } from 'rxjs';

export interface SystemStatus {
  id: number;
  message: string;
}

@Injectable({ providedIn: 'root' })
export class SystemStatusService {
  private readonly http = inject(HttpClient);
  private readonly endpoint = 'http://localhost:8080/api/health';

  getStatus(): Observable<SystemStatus> {
    return this.http.get<SystemStatus>(this.endpoint);
  }
}