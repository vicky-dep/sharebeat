import { TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { App } from './app';

describe('App', () => {
  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [App],
      providers: [provideHttpClient(), provideHttpClientTesting()]
    }).compileComponents();
  });

  afterEach(() => {
    TestBed.inject(HttpTestingController).verify();
  });

  it('should create the app', () => {
    const fixture = TestBed.createComponent(App);
    fixture.detectChanges();
    expect(fixture.componentInstance).toBeTruthy();
    TestBed.inject(HttpTestingController)
      .expectOne('http://localhost:8080/api/health')
      .flush({ id: 1, message: 'Mensaje servido por MySQL' });
  });

  it('should render the message received from the API', () => {
    const fixture = TestBed.createComponent(App);
    fixture.detectChanges();
    TestBed.inject(HttpTestingController)
      .expectOne('http://localhost:8080/api/health')
      .flush({ id: 1, message: 'Mensaje servido por MySQL' });
    fixture.detectChanges();

    const compiled = fixture.nativeElement as HTMLElement;
    expect(compiled.querySelector('h1')?.textContent).toContain('Estado del sistema');
    expect(compiled.querySelector('.record-id strong')?.textContent).toContain('1');
    expect(compiled.querySelector('.record-message p')?.textContent).toContain('Mensaje servido por MySQL');
  });
});
