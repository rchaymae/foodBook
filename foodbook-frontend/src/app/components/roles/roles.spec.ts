import { ComponentFixture, TestBed } from '@angular/core/testing';

import { Roles } from './roles';

describe('Roles', () => {
  let component: Roles;
  let fixture: ComponentFixture<Roles>;

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [Roles]
    })
    .compileComponents();

    fixture = TestBed.createComponent(Roles);
    component = fixture.componentInstance;
    fixture.detectChanges();
  });

  it('should create', () => {
    expect(component).toBeTruthy();
  });

  it('should not display a plaintext password', () => {
    const text = (fixture.nativeElement as HTMLElement).textContent ?? '';
    expect(text).toContain(component.maskedPassword);
    expect(text).not.toContain('chaymae01');
  });

  it('should update the displayed name through the ngModel input', async () => {
    const input = (fixture.nativeElement as HTMLElement).querySelectorAll('input')[1] as HTMLInputElement;
    input.value = 'Alice';
    input.dispatchEvent(new Event('input'));
    fixture.detectChanges();
    await fixture.whenStable();
    expect(component.userName).toBe('Alice');
    expect((fixture.nativeElement as HTMLElement).textContent).toContain('Alice');
  });
});
