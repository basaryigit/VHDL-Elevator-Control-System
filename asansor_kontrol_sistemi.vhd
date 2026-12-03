library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity asansor_kontrolcu is
    Port (
        clk : in STD_LOGIC;
        reset : in STD_LOGIC;
        
        -- Kat ça?r? butonlar?
        yukari_cagri : in STD_LOGIC_VECTOR(3 downto 0);    -- Yukar? ça?r? (0-3. katlar)
        asagi_cagri : in STD_LOGIC_VECTOR(3 downto 0);   -- A?a?? ça?r? (0-3. katlar)
        kat_butonlari : in STD_LOGIC_VECTOR(3 downto 0);
        
        -- Sensörler
        kapi_sensoru : in STD_LOGIC;  -- 1=kap? kapal?, 0=kap? aç?k
        asiri_yuk_sensoru : in STD_LOGIC; -- 1=a??r? yük var
        acil_durdur : in STD_LOGIC;
        
        -- Ç?k??lar
        mevcut_kat : out STD_LOGIC_VECTOR(3 downto 0);
        motor_yonu : out STD_LOGIC_VECTOR(1 downto 0);  -- 00=dur, 01=yukar?, 10=a?a??
        kapi_durumu : out STD_LOGIC;  -- 0=kapal?, 1=aç?k
        kat_gostergesi : out STD_LOGIC_VECTOR(3 downto 0)
    );
end asansor_kontrolcu;

architecture Behavioral of asansor_kontrolcu is
    
    type durum_tipi is (BEKLEME, YUKARI_HAREKET, ASAGI_HAREKET, KAPI_ACILIYOR, KAPI_ACIK, KAPI_KAPANIYOR, KAPI_KAPALI);
    signal mevcut_durum : durum_tipi := BEKLEME;
    
    signal mevcut_kat_kayit : integer range 0 to 3 := 0;
    signal hedef_kat : integer range 0 to 3 := 0;
    
    -- Zamanlama sinyalleri
    signal hareket_zamanlayici : integer range 0 to 300 := 0;
    signal kapi_zamanlayici : integer range 0 to 500 := 0;
    
    -- ?stek kay?tlar?
    signal yukari_istekler : STD_LOGIC_VECTOR(3 downto 0) := "0000";
    signal asagi_istekler : STD_LOGIC_VECTOR(3 downto 0) := "0000";
    signal kabin_istekleri : STD_LOGIC_VECTOR(3 downto 0) := "0000";
    
    -- Zamanlama sabitleri
    constant HAREKET_ZAMANI : integer := 250;
    constant KAPI_ACIK_ZAMAN : integer := 400;
    constant KAPI_ISLEM_ZAMANI : integer := 150;
    
begin

    -- ?stekleri kaydetme i?lemi
    process(clk, reset)
    begin
        if reset = '1' then
            yukari_istekler <= "0000";
            asagi_istekler <= "0000";
            kabin_istekleri <= "0000";
        elsif rising_edge(clk) then
            for i in 0 to 3 loop
                if yukari_cagri(i) = '1' then
                    yukari_istekler(i) <= '1';
                end if;
                if asagi_cagri(i) = '1' then
                    asagi_istekler(i) <= '1';
                end if;
                if kat_butonlari(i) = '1' then
                    kabin_istekleri(i) <= '1';
                end if;
            end loop;
            
            -- Mevcut kattaki istekleri temizle (kap? aç?kken)
            if mevcut_durum = KAPI_ACIK and kapi_zamanlayici = 1 then
                yukari_istekler(mevcut_kat_kayit) <= '0';
                asagi_istekler(mevcut_kat_kayit) <= '0';
                kabin_istekleri(mevcut_kat_kayit) <= '0';
            end if;
        end if;
    end process;
    
    -- Bir sonraki hedef kat? FCFS algoritmas?na göre belirle
    process(mevcut_kat_kayit, yukari_istekler, asagi_istekler, kabin_istekleri)
        variable tum_istekler : STD_LOGIC_VECTOR(3 downto 0);
    begin
        hedef_kat <= mevcut_kat_kayit;
        tum_istekler := yukari_istekler or asagi_istekler or kabin_istekleri;
        
        for i in 0 to 3 loop
            if tum_istekler(i) = '1' then
                hedef_kat <= i;
                exit;
            end if;
        end loop;
    end process;
    
    -- Ana durum makinesi (DÜZELT?LM??)
    process(clk, reset)
    begin
        if reset = '1' then
            mevcut_durum <= BEKLEME;
            mevcut_kat_kayit <= 0;
            hareket_zamanlayici <= 0;
            kapi_zamanlayici <= 0;
            
        elsif rising_edge(clk) then
            if acil_durdur = '1' then
                mevcut_durum <= BEKLEME;
            else
                case mevcut_durum is
                    when BEKLEME =>
                        if hedef_kat /= mevcut_kat_kayit then
                            if hedef_kat > mevcut_kat_kayit then
                                mevcut_durum <= YUKARI_HAREKET;
                            else
                                mevcut_durum <= ASAGI_HAREKET;
                            end if;
                            hareket_zamanlayici <= HAREKET_ZAMANI;
                        end if;
                        
                    when YUKARI_HAREKET =>
                        if hareket_zamanlayici > 0 then
                            hareket_zamanlayici <= hareket_zamanlayici - 1;
                        else
                            mevcut_kat_kayit <= mevcut_kat_kayit + 1;
                            if mevcut_kat_kayit = hedef_kat then
                                mevcut_durum <= KAPI_ACILIYOR;
                                kapi_zamanlayici <= KAPI_ISLEM_ZAMANI;
                            else
                                hareket_zamanlayici <= HAREKET_ZAMANI;
                            end if;
                        end if;
                        
                    when ASAGI_HAREKET =>
                        if hareket_zamanlayici > 0 then
                            hareket_zamanlayici <= hareket_zamanlayici - 1;
                        else
                            mevcut_kat_kayit <= mevcut_kat_kayit - 1;
                            if mevcut_kat_kayit = hedef_kat then
                                mevcut_durum <= KAPI_ACILIYOR;
                                kapi_zamanlayici <= KAPI_ISLEM_ZAMANI;
                            else
                                hareket_zamanlayici <= HAREKET_ZAMANI;
                            end if;
                        end if;
                        
                    when KAPI_ACILIYOR =>
                        if kapi_zamanlayici > 0 then
                            kapi_zamanlayici <= kapi_zamanlayici - 1;
                        else
                            mevcut_durum <= KAPI_ACIK;
                            kapi_zamanlayici <= KAPI_ACIK_ZAMAN;
                        end if;
                        
                    when KAPI_ACIK =>
                        if kapi_zamanlayici > 0 then
                            kapi_zamanlayici <= kapi_zamanlayici - 1;
                        else
                            -- Kap?y? kapatmaya çal??
                            mevcut_durum <= KAPI_KAPANIYOR;
                            kapi_zamanlayici <= KAPI_ISLEM_ZAMANI;
                        end if;
                        
                    when KAPI_KAPANIYOR =>
                        if kapi_zamanlayici > 0 then
                            kapi_zamanlayici <= kapi_zamanlayici - 1;
                        else
                            -- Kap? kapand? m? kontrol et
                            if kapi_sensoru = '1' and asiri_yuk_sensoru = '0' then
                                mevcut_durum <= KAPI_KAPALI;
                            else
                                -- Kap? kapanmad?ysa veya a??r? yük varsa tekrar aç
                                mevcut_durum <= KAPI_ACILIYOR;
                                kapi_zamanlayici <= KAPI_ISLEM_ZAMANI;
                            end if;
                        end if;
                        
                    when KAPI_KAPALI =>
                        -- Kap? kapal?, hareket için haz?r
                        mevcut_durum <= BEKLEME;
                        
                end case;
            end if;
        end if;
    end process;
    
    -- Ç?k?? sinyallerini ayarla (DÜZELT?LM??)
    process(mevcut_durum, mevcut_kat_kayit)
    begin
        -- Varsay?lan de?erler
        motor_yonu <= "00"; -- Dur
        kapi_durumu <= '0'; -- Kapal?
        kat_gostergesi <= "0000";
        
        case mevcut_durum is
            when YUKARI_HAREKET =>
                motor_yonu <= "01"; -- Yukar?
                kapi_durumu <= '0'; -- Kapal?
                
            when ASAGI_HAREKET =>
                motor_yonu <= "10"; -- A?a??
                kapi_durumu <= '0'; -- Kapal?
                
            when KAPI_ACILIYOR | KAPI_ACIK =>
                motor_yonu <= "00"; -- Dur
                kapi_durumu <= '1'; -- Aç?k
                
            when KAPI_KAPANIYOR =>
                motor_yonu <= "00"; -- Dur
                kapi_durumu <= '0'; -- Kapal? (kapan?yor)
                
            when KAPI_KAPALI =>
                motor_yonu <= "00"; -- Dur
                kapi_durumu <= '0'; -- Kapal?
                
            when BEKLEME =>
                motor_yonu <= "00"; -- Dur
                kapi_durumu <= '0'; -- Kapal?
                
        end case;
        
        -- Mevcut kat göstergesi
        case mevcut_kat_kayit is
            when 0 => kat_gostergesi <= "0001";
            when 1 => kat_gostergesi <= "0010";
            when 2 => kat_gostergesi <= "0100";
            when 3 => kat_gostergesi <= "1000";
        end case;
    end process;
    
    -- Mevcut kat ç?k???
    process(mevcut_kat_kayit)
    begin
        case mevcut_kat_kayit is
            when 0 => mevcut_kat <= "0001";
            when 1 => mevcut_kat <= "0010";
            when 2 => mevcut_kat <= "0100";
            when 3 => mevcut_kat <= "1000";
        end case;
    end process;

end Behavioral;